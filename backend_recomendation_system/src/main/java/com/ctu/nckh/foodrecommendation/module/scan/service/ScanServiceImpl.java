package com.ctu.nckh.foodrecommendation.module.scan.service;

import com.ctu.nckh.foodrecommendation.common.client.AiServiceClient;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.common.util.ImageMagicByteValidator;
import com.ctu.nckh.foodrecommendation.common.util.TextNormalizer;
import com.ctu.nckh.foodrecommendation.config.AiServiceProperties;
import com.ctu.nckh.foodrecommendation.entity.ScanSession;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.service.IngredientService;
import com.ctu.nckh.foodrecommendation.module.scan.dto.ScanSessionDTO;
import com.ctu.nckh.foodrecommendation.module.suggestion.service.RecipeSuggestionService;
import com.ctu.nckh.foodrecommendation.repository.ScanSessionRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.*;

/**
 * Nghiệp vụ quét ảnh: xác thực ảnh -> gọi AI Service (ngoài transaction) -> khớp nguyên liệu DB -> gợi ý món -> lưu scan_sessions.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ScanServiceImpl implements ScanService {

    private final AiServiceClient aiServiceClient;
    private final AiServiceProperties aiProperties;
    private final IngredientService ingredientService;
    private final RecipeSuggestionService recipeSuggestionService;
    private final ScanSessionRepository scanSessionRepository;
    private final TransactionTemplate transactionTemplate;

    @Override
    public ScanSessionDTO createScan(byte[] imageBytes, String filename, String userId, Map<String, Object> preferences) {
        String safeFilename = ImageMagicByteValidator.sanitizeFilename(filename);
        String mimeType = ImageMagicByteValidator.validateAndDetectMimeType(imageBytes, safeFilename);

        // Bước 1: Gọi food-ai-service NGOÀI @Transactional
        AiServiceClient.VisionDetectionResult visionResult =
                aiServiceClient.detectIngredients(imageBytes, safeFilename, mimeType, preferences);

        // Bước 2: Khớp nguyên liệu với bảng ingredients (từ Caffeine cache)
        Map<String, IngredientDTO> lookup = ingredientService.getNormalizedIngredientLookup();
        List<Map<String, Object>> matched = matchIngredients(visionResult.detections(), lookup);
        List<String> matchedNames = extractMatchedIngredientNames(matched);

        // Bước 3: Gợi ý công thức dựa trên nguyên liệu đã nhận diện
        Map<String, Object> recipeSuggestion = null;
        if (!matchedNames.isEmpty()) {
            try {
                recipeSuggestion = recipeSuggestionService.generateRecipeSuggestion(matchedNames, preferences, 30);
            } catch (Exception ex) {
                log.error("Unexpected error getting recipe suggestion during scan", ex);
                recipeSuggestion = Map.of(
                        "error", true,
                        "error_code", "INTERNAL_ERROR",
                        "message", ex.getMessage() != null ? ex.getMessage() : "Suggestion failed",
                        "alternative_recipes", Collections.emptyList()
                );
            }
        }

        // Bước 4: Lưu phiên quét trong Transaction ngắn
        Map<String, Object> finalRecipeSuggestion = recipeSuggestion;
        ScanSession saved = transactionTemplate.execute(status -> {
            ScanSession session = new ScanSession();
            session.setUserId(userId);
            session.setImageName(safeFilename);
            session.setVisionProvider(aiProperties.getVisionProvider() != null && !aiProperties.getVisionProvider().isBlank()
                    ? aiProperties.getVisionProvider() : "food_ai_service");
            session.setRawDetections(visionResult.detections());
            session.setMatchedIngredients(matched);
            session.setAiSuggestion(visionResult.aiSuggestion());
            session.setRecipeSuggestion(finalRecipeSuggestion);
            return scanSessionRepository.save(session);
        });

        return toDto(saved);
    }

    @Override
    public ScanSessionDTO getScanById(String scanId) {
        ScanSession session = scanSessionRepository.findById(scanId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Scan session not found"));
        return toDto(session);
    }

    private List<Map<String, Object>> matchIngredients(
            List<Map<String, Object>> detections,
            Map<String, IngredientDTO> lookup
    ) {
        List<Map<String, Object>> matched = new ArrayList<>();
        if (detections == null) {
            return matched;
        }
        for (Map<String, Object> item : detections) {
            String rawName = item.get("name") == null ? "" : String.valueOf(item.get("name"));
            Object confidence = item.get("confidence");
            String normalized = TextNormalizer.normalize(rawName);
            IngredientDTO ingredient = lookup.get(normalized);

            Map<String, Object> entry = new LinkedHashMap<>();
            entry.put("detected_name", rawName);
            entry.put("normalized_name", normalized);
            entry.put("confidence", confidence);
            entry.put("matched", ingredient != null);
            entry.put("ingredient", ingredient);
            entry.put("is_manual", false);
            matched.add(entry);
        }
        return matched;
    }

    @SuppressWarnings("unchecked")
    private List<String> extractMatchedIngredientNames(List<Map<String, Object>> matchedIngredients) {
        List<String> names = new ArrayList<>();
        for (Map<String, Object> item : matchedIngredients) {
            if (Boolean.TRUE.equals(item.get("matched")) && item.get("ingredient") != null) {
                Object ingObj = item.get("ingredient");
                if (ingObj instanceof IngredientDTO dto && dto.getName() != null && !dto.getName().isBlank()) {
                    names.add(dto.getName());
                } else if (ingObj instanceof Map<?, ?> map) {
                    Object nameObj = ((Map<String, Object>) map).get("name");
                    if (nameObj != null && !String.valueOf(nameObj).isBlank()) {
                        names.add(String.valueOf(nameObj));
                    }
                }
            }
        }
        return names;
    }

    private ScanSessionDTO toDto(ScanSession session) {
        List<String> matchedNames = extractMatchedIngredientNames(session.getMatchedIngredients());
        return new ScanSessionDTO(
                session.getId(),
                session.getUserId(),
                session.getImageName(),
                session.getVisionProvider(),
                session.getRawDetections() != null ? session.getRawDetections() : Collections.emptyList(),
                session.getMatchedIngredients() != null ? session.getMatchedIngredients() : Collections.emptyList(),
                matchedNames,
                session.getAiSuggestion(),
                session.getRecipeSuggestion(),
                session.getCreatedAt()
        );
    }
}
