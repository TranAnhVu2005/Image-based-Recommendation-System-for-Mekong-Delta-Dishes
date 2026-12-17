package com.ctu.nckh.foodrecommendation.common.client;

import com.ctu.nckh.foodrecommendation.config.AiServiceProperties;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.HttpStatusCodeException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;

import java.net.SocketTimeoutException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * HTTP Client giao tiếp với microservice food-ai-service (Vision, Recipe Suggest RAG, Chat RAG).
 * Luôn chạy NGOÀI @Transactional để không giữ khóa database khi chờ AI phản hồi.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class AiServiceClient {

    private final RestClient aiRestClient;
    private final AiServiceProperties properties;
    private final ObjectMapper objectMapper;

    public VisionDetectionResult detectIngredients(
            byte[] imageBytes,
            String filename,
            String mimeType,
            Map<String, Object> preferences
    ) {
        String endpoint = buildAnalyzeImageEndpoint();
        MultiValueMap<String, Object> body = new LinkedMultiValueMap<>();

        ByteArrayResource resource = new ByteArrayResource(imageBytes) {
            @Override
            public String getFilename() {
                return filename != null && !filename.isBlank() ? filename : "upload.jpg";
            }
        };
        body.add("image", resource);

        if (preferences != null && !preferences.isEmpty()) {
            try {
                body.add("recipe_chunks", objectMapper.writeValueAsString(preferences));
            } catch (Exception e) {
                log.warn("Failed to serialize preferences for vision request", e);
            }
        }

        try {
            RestClient.RequestBodySpec req = aiRestClient.post()
                    .uri(endpoint)
                    .contentType(MediaType.MULTIPART_FORM_DATA);

            if (properties.getApiKey() != null && !properties.getApiKey().isBlank()) {
                req = req.header("Authorization", "Bearer " + properties.getApiKey().trim());
            }

            @SuppressWarnings("unchecked")
            Map<String, Object> parsed = req.body(body).retrieve().body(Map.class);
            return parseVisionResponse(parsed);
        } catch (HttpStatusCodeException ex) {
            throw new AiServiceException("Vision service HTTP error " + ex.getStatusCode().value(), ex.getStatusCode().value(), ex);
        } catch (ResourceAccessException ex) {
            if (ex.getCause() instanceof SocketTimeoutException) {
                throw new AiServiceException("Vision service timed out", 504, ex);
            }
            throw new AiServiceException("Vision service connection failed", 503, ex);
        } catch (AiServiceException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new AiServiceException("Unexpected vision service error: " + ex.getMessage(), 500, ex);
        }
    }

    @SuppressWarnings("unchecked")
    public Map<String, Object> suggestRecipe(Map<String, Object> payload) {
        String endpoint = buildEndpoint("/api/ai/recipe-suggest");
        try {
            return aiRestClient.post()
                    .uri(endpoint)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .body(Map.class);
        } catch (HttpStatusCodeException ex) {
            throw new AiServiceException("AI service HTTP error: " + ex.getStatusCode().value(), ex.getStatusCode().value(), ex);
        } catch (ResourceAccessException ex) {
            if (ex.getCause() instanceof SocketTimeoutException) {
                throw new AiServiceException("AI service timeout", 504, ex);
            }
            throw new AiServiceException("Cannot connect to AI service", 503, ex);
        } catch (Exception ex) {
            throw new AiServiceException("Unexpected AI service error: " + ex.getMessage(), 500, ex);
        }
    }

    @SuppressWarnings("unchecked")
    public ChatAiReply sendChatMessage(String sessionId, String sessionTitle, String message,
                                       List<Map<String, Object>> recipes, List<String> userPantry) {
        String chatBase = buildEndpoint("/api/ai/chat");
        String endpoint = chatBase + "/sessions/" + sessionId + "/messages";

        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("message", message);
        payload.put("recipes", recipes != null ? recipes : Collections.emptyList());
        payload.put("user_pantry", userPantry != null ? userPantry : Collections.emptyList());

        try {
            Map<String, Object> parsed = aiRestClient.post()
                    .uri(endpoint)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .body(Map.class);
            return extractChatReply(parsed);
        } catch (HttpStatusCodeException ex) {
            if (ex.getStatusCode().value() == 404) {
                ensureAiSession(chatBase, sessionTitle);
                Map<String, Object> retried = aiRestClient.post()
                        .uri(endpoint)
                        .contentType(MediaType.APPLICATION_JSON)
                        .body(payload)
                        .retrieve()
                        .body(Map.class);
                return extractChatReply(retried);
            }
            throw new AiServiceException("AI chat HTTP error: " + ex.getStatusCode().value(), ex.getStatusCode().value(), ex);
        } catch (ResourceAccessException ex) {
            throw new AiServiceException("AI chat connection failed", 503, ex);
        }
    }

    private void ensureAiSession(String chatBase, String title) {
        try {
            Map<String, Object> payload = Map.of("title", title != null ? title : "Chat");
            aiRestClient.post()
                    .uri(chatBase + "/sessions")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .toBodilessEntity();
        } catch (Exception ex) {
            log.warn("Failed to pre-create AI chat session: {}", ex.getMessage());
        }
    }

    @SuppressWarnings("unchecked")
    private ChatAiReply extractChatReply(Map<String, Object> parsed) {
        if (parsed == null || !Boolean.TRUE.equals(parsed.get("success"))) {
            String msg = parsed != null ? String.valueOf(parsed.getOrDefault("message", "AI service error")) : "Empty AI response";
            throw new AiServiceException(msg, 502);
        }
        Map<String, Object> data = (Map<String, Object>) parsed.getOrDefault("data", Collections.emptyMap());
        Map<String, Object> assistantMsg = (Map<String, Object>) data.getOrDefault("assistant_message", Collections.emptyMap());
        String content = String.valueOf(assistantMsg.getOrDefault("content", "Không có phản hồi từ AI"));
        Object suggestedRaw = assistantMsg.get("suggested_recipes");
        if (suggestedRaw == null) {
            suggestedRaw = data.get("suggested_recipes");
        }
        List<Map<String, Object>> suggested = suggestedRaw instanceof List<?> list
                ? (List<Map<String, Object>>) list
                : Collections.emptyList();
        return new ChatAiReply(content, suggested);
    }

    @SuppressWarnings("unchecked")
    private VisionDetectionResult parseVisionResponse(Map<String, Object> parsed) {
        if (parsed == null) {
            return new VisionDetectionResult(Collections.emptyList(), null);
        }

        // Format chuẩn mới: { "detections": [ { "label" | "label_en" | "name", "confidence" } ] }
        if (parsed.containsKey("detections")) {
            Object raw = parsed.get("detections");
            List<Map<String, Object>> detections = new ArrayList<>();
            if (raw instanceof List<?> list) {
                for (Object obj : list) {
                    if (obj instanceof Map<?, ?> item) {
                        String name = firstNonBlank(item.get("label"), item.get("label_en"), item.get("name"));
                        if (!name.isEmpty()) {
                            Map<String, Object> entry = new LinkedHashMap<>();
                            entry.put("name", name);
                            entry.put("confidence", item.get("confidence"));
                            detections.add(entry);
                        }
                    }
                }
            }
            return new VisionDetectionResult(detections, null);
        }

        // Format legacy: { "success": true, "data": { "ingredients": [...], "ai_suggestion": ... } }
        List<?> rawIngredients = Collections.emptyList();
        Map<String, Object> aiSuggestion = null;
        if (parsed.containsKey("success")) {
            if (!Boolean.TRUE.equals(parsed.get("success"))) {
                throw new AiServiceException("AI Service error: " + parsed.getOrDefault("message", "Unknown error"), 502);
            }
            Object dataObj = parsed.get("data");
            if (dataObj instanceof Map<?, ?> dataMap) {
                Object ingObj = dataMap.get("ingredients");
                if (ingObj instanceof List<?> list) {
                    rawIngredients = list;
                }
                Object sugObj = dataMap.get("ai_suggestion");
                if (sugObj instanceof Map<?, ?> sugMap) {
                    aiSuggestion = (Map<String, Object>) sugMap;
                }
            }
        }

        List<Map<String, Object>> normalized = new ArrayList<>();
        for (Object item : rawIngredients) {
            if (item instanceof String s && !s.isBlank()) {
                Map<String, Object> entry = new LinkedHashMap<>();
                entry.put("name", s.trim());
                entry.put("confidence", null);
                normalized.add(entry);
            } else if (item instanceof Map<?, ?> map) {
                String name = firstNonBlank(map.get("name"), map.get("label"), map.get("label_en"));
                if (!name.isEmpty()) {
                    Map<String, Object> entry = new LinkedHashMap<>();
                    entry.put("name", name);
                    entry.put("confidence", map.get("confidence"));
                    normalized.add(entry);
                }
            }
        }
        return new VisionDetectionResult(normalized, aiSuggestion);
    }

    private String firstNonBlank(Object... values) {
        for (Object v : values) {
            if (v != null) {
                String s = String.valueOf(v).trim();
                if (!s.isEmpty()) {
                    return s;
                }
            }
        }
        return "";
    }

    private String buildAnalyzeImageEndpoint() {
        String configured = properties.getVisionEndpoint();
        if (configured != null && !configured.isBlank()) {
            return configured.trim();
        }
        return buildEndpoint("/api/ai/analyze-image");
    }

    private String buildEndpoint(String path) {
        String base = (properties.getBaseUrl() == null || properties.getBaseUrl().isBlank()
                ? "http://127.0.0.1:8000"
                : properties.getBaseUrl())
                .replaceAll("/+$", "");
        if (base.endsWith("/api/ai")) {
            base = base.substring(0, base.length() - "/api/ai".length());
        }
        return base + path;
    }

    public record VisionDetectionResult(
            List<Map<String, Object>> detections,
            Map<String, Object> aiSuggestion
    ) {}

    public record ChatAiReply(
            String content,
            List<Map<String, Object>> suggestedRecipes
    ) {}
}
