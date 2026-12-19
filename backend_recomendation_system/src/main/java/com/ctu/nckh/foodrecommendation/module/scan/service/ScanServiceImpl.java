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
 * Nghiệp vụ quét ảnh: xác thực magic bytes -> gọi AI Service (tách ngoài {@code @Transactional} để không giữ khóa DB)
 * -> khớp nguyên liệu trong bảng {@code ingredients} -> gợi ý món -> lưu {@code scan_sessions}
 * (gói metadata {@code _vision_meta} vào JSON {@code ai_suggestion} để không phải đổi schema {@code ddl-auto=validate}).
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ScanServiceImpl implements ScanService {

    private static final String VISION_META_KEY = "_vision_meta";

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

        String resolvedProvider = resolveVisionProvider(visionResult.modelName());
        Map<String, Object> persistedAiSuggestion = attachVisionMeta(
                visionResult.aiSuggestion(),
                visionResult.modelName(),
                visionResult.inferenceTimeMs(),
                visionResult.imageSize()
        );

        // Bước 4: Lưu phiên quét trong Transaction ngắn
        Map<String, Object> finalRecipeSuggestion = recipeSuggestion;
        ScanSession saved = transactionTemplate.execute(status -> {
            ScanSession session = new ScanSession();
            session.setUserId(userId);
            session.setImageName(safeFilename);
            session.setVisionProvider(resolvedProvider);
            session.setRawDetections(visionResult.detections());
            session.setMatchedIngredients(matched);
            session.setAiSuggestion(persistedAiSuggestion);
            session.setRecipeSuggestion(finalRecipeSuggestion);
            return scanSessionRepository.save(session);
        });

        return toDto(saved, visionResult.modelName(), visionResult.inferenceTimeMs(), visionResult.imageSize());
    }

    @Override
    public ScanSessionDTO getScanById(String scanId) {
        ScanSession session = scanSessionRepository.findById(scanId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Scan session not found"));
        return toDto(session, null, null, null);
    }

    private String resolveVisionProvider(String modelName) {
        if (modelName != null && !modelName.isBlank()) {
            String trimmed = modelName.trim();
            return trimmed.length() > 50 ? trimmed.substring(0, 50) : trimmed;
        }
        return aiProperties.getVisionProvider() != null && !aiProperties.getVisionProvider().isBlank()
                ? aiProperties.getVisionProvider()
                : "food_ai_service";
    }

    private Map<String, Object> attachVisionMeta(
            Map<String, Object> existingAiSuggestion,
            String modelName,
            Double inferenceTimeMs,
            Map<String, Integer> imageSize
    ) {
        if (modelName == null && inferenceTimeMs == null && imageSize == null) {
            return existingAiSuggestion;
        }
        Map<String, Object> copy = existingAiSuggestion != null
                ? new LinkedHashMap<>(existingAiSuggestion)
                : new LinkedHashMap<>();
        Map<String, Object> meta = new LinkedHashMap<>();
        if (modelName != null) meta.put("model_name", modelName);
        if (inferenceTimeMs != null) meta.put("inference_time_ms", inferenceTimeMs);
        if (imageSize != null) meta.put("image_size", imageSize);
        copy.put(VISION_META_KEY, meta);
        return copy;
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
            String labelEn = item.get("label_en") == null ? null : String.valueOf(item.get("label_en"));
            Object confidence = item.get("confidence");
            Object bbox = item.get("bbox");

            String normalized = TextNormalizer.normalize(rawName);
            IngredientDTO ingredient = lookup.get(normalized);
            if (ingredient == null && labelEn != null && !labelEn.isBlank()) {
                ingredient = lookup.get(TextNormalizer.normalize(labelEn));
            }

            Map<String, Object> entry = new LinkedHashMap<>();
            entry.put("detected_name", rawName);
            if (labelEn != null && !labelEn.isBlank()) {
                entry.put("label_en", labelEn);
            }
            entry.put("normalized_name", normalized);
            entry.put("confidence", confidence);
            if (bbox != null) {
                entry.put("bbox", bbox);
            }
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
        if (matchedIngredients == null) {
            return names;
        }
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

    @SuppressWarnings("unchecked")
    private ScanSessionDTO toDto(
            ScanSession session,
            String directModelName,
            Double directInferenceMs,
            Map<String, Integer> directImageSize
    ) {
        String modelName = directModelName;
        Double inferenceMs = directInferenceMs;
        Map<String, Integer> imageSize = directImageSize;

        Map<String, Object> aiSuggestionOut = session.getAiSuggestion();
        if (aiSuggestionOut != null && aiSuggestionOut.get(VISION_META_KEY) instanceof Map<?, ?> meta) {
            if (modelName == null && meta.get("model_name") != null) {
                modelName = String.valueOf(meta.get("model_name"));
            }
            if (inferenceMs == null && meta.get("inference_time_ms") instanceof Number n) {
                inferenceMs = n.doubleValue();
            }
            if (imageSize == null && meta.get("image_size") instanceof Map<?, ?> sizeMap) {
                Object w = sizeMap.get("width");
                Object h = sizeMap.get("height");
                if (w instanceof Number wn && h instanceof Number hn) {
                    Map<String, Integer> parsed = new LinkedHashMap<>();
                    parsed.put("width", wn.intValue());
                    parsed.put("height", hn.intValue());
                    imageSize = parsed;
                }
            }
            if (aiSuggestionOut.size() == 1) {
                aiSuggestionOut = null;
            } else {
                Map<String, Object> cleaned = new LinkedHashMap<>(aiSuggestionOut);
                cleaned.remove(VISION_META_KEY);
                aiSuggestionOut = cleaned;
            }
        }

        if (modelName == null) {
            modelName = session.getVisionProvider();
        }

        List<String> matchedNames = extractMatchedIngredientNames(session.getMatchedIngredients());
        return new ScanSessionDTO(
                session.getId(),
                session.getUserId(),
                session.getImageName(),
                session.getVisionProvider(),
                modelName,
                inferenceMs,
                imageSize,
                session.getRawDetections() != null ? session.getRawDetections() : Collections.emptyList(),
                session.getMatchedIngredients() != null ? session.getMatchedIngredients() : Collections.emptyList(),
                matchedNames,
                aiSuggestionOut,
                session.getRecipeSuggestion(),
                session.getCreatedAt()
        );
    }
}
