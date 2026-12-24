package com.ctu.nckh.foodrecommendation.common.client;

import com.ctu.nckh.foodrecommendation.config.AiServiceProperties;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Qualifier;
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
 * HTTP Client giao tiếp với microservice food-ai-service (Health, Vision, Recipe Suggest RAG, Chat RAG).
 * Luôn chạy NGOÀI @Transactional để không giữ khóa database khi chờ AI phản hồi.
 */
@Slf4j
@Component
public class AiServiceClient {

    private final RestClient aiRestClient;
    private final RestClient aiHealthRestClient;
    private final AiServiceProperties properties;
    private final ObjectMapper objectMapper;

    public AiServiceClient(
            @Qualifier("aiRestClient") RestClient aiRestClient,
            @Qualifier("aiHealthRestClient") RestClient aiHealthRestClient,
            AiServiceProperties properties,
            ObjectMapper objectMapper
    ) {
        this.aiRestClient = aiRestClient;
        this.aiHealthRestClient = aiHealthRestClient;
        this.properties = properties;
        this.objectMapper = objectMapper;
    }

    /**
     * Kiểm tra trạng thái hoạt động trực tiếp của food-ai-service với timeout ngắn (2s).
     * Không ném ngoại lệ ra ngoài để /health của Backend luôn phản hồi nhanh 200 OK.
     */
    @SuppressWarnings("unchecked")
    public AiHealthStatus checkHealth() {
        String endpoint = buildEndpoint("/health");
        long startNs = System.nanoTime();
        try {
            Map<String, Object> body = aiHealthRestClient.get()
                    .uri(endpoint)
                    .retrieve()
                    .body(Map.class);
            long latencyMs = Math.max(1L, (System.nanoTime() - startNs) / 1_000_000L);
            if (body == null) {
                return AiHealthStatus.offline("Empty health response", latencyMs);
            }

            String status = String.valueOf(body.getOrDefault("status", "healthy"));
            String activeDetector = asNullableString(body.get("active_detector"));
            boolean detectorLoaded = Boolean.TRUE.equals(body.get("detector_loaded"));
            List<String> availableDetectors = extractStringList(body.get("available_detectors"));
            Integer ragRecipesCount = asNullableInt(body.get("rag_recipes_count"));

            String llmProvider = null;
            String llmModel = null;
            boolean llmConfigured = false;
            Object llmObj = body.get("llm");
            if (llmObj instanceof Map<?, ?> llmMap) {
                llmProvider = asNullableString(llmMap.get("provider"));
                llmModel = asNullableString(llmMap.get("model"));
                llmConfigured = Boolean.TRUE.equals(llmMap.get("configured"));
            }

            return new AiHealthStatus(
                    true,
                    status,
                    activeDetector,
                    detectorLoaded,
                    availableDetectors,
                    ragRecipesCount,
                    llmProvider,
                    llmModel,
                    llmConfigured,
                    latencyMs,
                    asNullableString(body.get("detector_error"))
            );
        } catch (Exception ex) {
            long latencyMs = Math.max(1L, (System.nanoTime() - startNs) / 1_000_000L);
            return AiHealthStatus.offline(ex.getMessage(), latencyMs);
        }
    }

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
            RestClient.RequestBodySpec req = applyAuthHeader(
                    aiRestClient.post()
                            .uri(endpoint)
                            .contentType(MediaType.MULTIPART_FORM_DATA)
            );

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
            RestClient.RequestBodySpec req = applyAuthHeader(
                    aiRestClient.post()
                            .uri(endpoint)
                            .contentType(MediaType.APPLICATION_JSON)
            );
            return req.body(payload).retrieve().body(Map.class);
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
    public ChatAiReply sendChatMessage(
            String sessionId,
            String sessionTitle,
            String message,
            List<Map<String, Object>> recipes,
            List<String> userPantry
    ) {
        return sendChatMessage(sessionId, sessionTitle, message, recipes, userPantry, Collections.emptyMap());
    }

    @SuppressWarnings("unchecked")
    public ChatAiReply sendChatMessage(
            String sessionId,
            String sessionTitle,
            String message,
            List<Map<String, Object>> recipes,
            List<String> userPantry,
            Map<String, Object> userContext
    ) {
        String chatBase = buildEndpoint("/api/ai/chat");
        String endpoint = chatBase + "/sessions/" + sessionId + "/messages";

        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("message", message);
        payload.put("recipes", recipes != null ? recipes : Collections.emptyList());
        payload.put("user_pantry", userPantry != null ? userPantry : Collections.emptyList());
        if (userContext != null && !userContext.isEmpty()) {
            payload.put("user_context", userContext);
        }

        try {
            Map<String, Object> parsed = applyAuthHeader(
                    aiRestClient.post()
                            .uri(endpoint)
                            .contentType(MediaType.APPLICATION_JSON)
            ).body(payload).retrieve().body(Map.class);
            return extractChatReply(parsed);
        } catch (HttpStatusCodeException ex) {
            if (ex.getStatusCode().value() == 404) {
                ensureAiSession(chatBase, sessionId, sessionTitle);
                Map<String, Object> retried = applyAuthHeader(
                        aiRestClient.post()
                                .uri(endpoint)
                                .contentType(MediaType.APPLICATION_JSON)
                ).body(payload).retrieve().body(Map.class);
                return extractChatReply(retried);
            }
            throw new AiServiceException("AI chat HTTP error: " + ex.getStatusCode().value(), ex.getStatusCode().value(), ex);
        } catch (ResourceAccessException ex) {
            throw new AiServiceException("AI chat connection failed", 503, ex);
        }
    }

    private RestClient.RequestBodySpec applyAuthHeader(RestClient.RequestBodySpec req) {
        if (properties.getApiKey() != null && !properties.getApiKey().isBlank()) {
            return req.header("Authorization", "Bearer " + properties.getApiKey().trim());
        }
        return req;
    }

    private void ensureAiSession(String chatBase, String sessionId, String title) {
        try {
            Map<String, Object> payload = new LinkedHashMap<>();
            if (sessionId != null && !sessionId.isBlank()) {
                payload.put("id", sessionId);
            }
            payload.put("title", title != null ? title : "Chat");
            applyAuthHeader(
                    aiRestClient.post()
                            .uri(chatBase + "/sessions")
                            .contentType(MediaType.APPLICATION_JSON)
            ).body(payload).retrieve().toBodilessEntity();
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

        // Format chuẩn /api/v1/ingredients/detect: { "model", "inference_time_ms", "image_size", "detections": [...] }
        if (parsed.containsKey("detections")) {
            List<Map<String, Object>> detections = normalizeDetectionList(parsed.get("detections"));
            return new VisionDetectionResult(
                    detections,
                    null,
                    asNullableString(parsed.get("model")),
                    asNullableDouble(parsed.get("inference_time_ms")),
                    extractImageSize(parsed.get("image_size"))
            );
        }

        // Format Backend /api/ai/analyze-image: { "success": true, "data": { "model", "inference_time_ms", "image_size", "ingredients": [...], "detections": [...], "ai_suggestion": ... } }
        List<?> rawItems = Collections.emptyList();
        Map<String, Object> aiSuggestion = null;
        String modelName = null;
        Double inferenceTimeMs = null;
        Map<String, Integer> imageSize = null;

        if (parsed.containsKey("success")) {
            if (!Boolean.TRUE.equals(parsed.get("success"))) {
                throw new AiServiceException("AI Service error: " + parsed.getOrDefault("message", "Unknown error"), 502);
            }
            Object dataObj = parsed.get("data");
            if (dataObj instanceof Map<?, ?> dataMap) {
                modelName = asNullableString(dataMap.get("model"));
                inferenceTimeMs = asNullableDouble(dataMap.get("inference_time_ms"));
                imageSize = extractImageSize(dataMap.get("image_size"));

                Object ingObj = dataMap.get("ingredients");
                if (ingObj instanceof List<?> list && !list.isEmpty()) {
                    rawItems = list;
                } else if (dataMap.get("detections") instanceof List<?> detList) {
                    rawItems = detList;
                }

                Object sugObj = dataMap.get("ai_suggestion");
                if (sugObj instanceof Map<?, ?> sugMap) {
                    aiSuggestion = (Map<String, Object>) sugMap;
                }
            }
        }

        List<Map<String, Object>> normalized = normalizeDetectionList(rawItems);
        return new VisionDetectionResult(normalized, aiSuggestion, modelName, inferenceTimeMs, imageSize);
    }

    private List<Map<String, Object>> normalizeDetectionList(Object rawObj) {
        List<Map<String, Object>> normalized = new ArrayList<>();
        if (!(rawObj instanceof List<?> rawList)) {
            return normalized;
        }
        for (Object item : rawList) {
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
                    String labelEn = asNullableString(map.get("label_en"));
                    if (labelEn != null) {
                        entry.put("label_en", labelEn);
                    }
                    entry.put("confidence", map.get("confidence"));
                    List<Integer> bbox = extractBbox(map.get("bbox"));
                    if (bbox != null) {
                        entry.put("bbox", bbox);
                    }
                    normalized.add(entry);
                }
            }
        }
        return normalized;
    }

    private List<Integer> extractBbox(Object raw) {
        if (!(raw instanceof List<?> list) || list.size() != 4) {
            return null;
        }
        List<Integer> coords = new ArrayList<>(4);
        for (Object v : list) {
            Integer n = asNullableInt(v);
            if (n == null) {
                return null;
            }
            coords.add(n);
        }
        return coords;
    }

    private Map<String, Integer> extractImageSize(Object raw) {
        if (!(raw instanceof Map<?, ?> map)) {
            return null;
        }
        Integer width = asNullableInt(map.get("width"));
        Integer height = asNullableInt(map.get("height"));
        if (width == null || height == null || width <= 0 || height <= 0) {
            return null;
        }
        Map<String, Integer> size = new LinkedHashMap<>();
        size.put("width", width);
        size.put("height", height);
        return size;
    }

    private List<String> extractStringList(Object raw) {
        if (!(raw instanceof List<?> list)) {
            return Collections.emptyList();
        }
        List<String> out = new ArrayList<>();
        for (Object item : list) {
            if (item != null) {
                String s = String.valueOf(item).trim();
                if (!s.isEmpty()) {
                    out.add(s);
                }
            }
        }
        return out;
    }

    private String asNullableString(Object value) {
        if (value == null) return null;
        String s = String.valueOf(value).trim();
        return s.isEmpty() ? null : s;
    }

    private Integer asNullableInt(Object value) {
        if (value instanceof Number n) return n.intValue();
        if (value == null) return null;
        try {
            return (int) Math.round(Double.parseDouble(String.valueOf(value).trim()));
        } catch (NumberFormatException ignored) {
            return null;
        }
    }

    private Double asNullableDouble(Object value) {
        if (value instanceof Number n) return n.doubleValue();
        if (value == null) return null;
        try {
            return Double.parseDouble(String.valueOf(value).trim());
        } catch (NumberFormatException ignored) {
            return null;
        }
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
            Map<String, Object> aiSuggestion,
            String modelName,
            Double inferenceTimeMs,
            Map<String, Integer> imageSize
    ) {
        public VisionDetectionResult(
                List<Map<String, Object>> detections,
                Map<String, Object> aiSuggestion
        ) {
            this(detections, aiSuggestion, null, null, null);
        }
    }

    public record ChatAiReply(
            String content,
            List<Map<String, Object>> suggestedRecipes
    ) {}

    public record AiHealthStatus(
            boolean online,
            String status,
            String activeDetector,
            boolean detectorLoaded,
            List<String> availableDetectors,
            Integer ragRecipesCount,
            String llmProvider,
            String llmModel,
            boolean llmConfigured,
            long latencyMs,
            String error
    ) {
        public static AiHealthStatus offline(String error, long latencyMs) {
            return new AiHealthStatus(
                    false,
                    "offline",
                    null,
                    false,
                    Collections.emptyList(),
                    null,
                    null,
                    null,
                    false,
                    latencyMs,
                    error
            );
        }

        public Map<String, Object> toMap() {
            Map<String, Object> map = new LinkedHashMap<>();
            map.put("online", online);
            map.put("status", status);
            map.put("active_detector", activeDetector);
            map.put("detector_loaded", detectorLoaded);
            map.put("available_detectors", availableDetectors);
            map.put("rag_recipes_count", ragRecipesCount);
            map.put("llm_provider", llmProvider);
            map.put("llm_model", llmModel);
            map.put("llm_configured", llmConfigured);
            map.put("latency_ms", latencyMs);
            if (error != null && !error.isBlank()) {
                map.put("error", error);
            }
            return map;
        }
    }
}
