package com.ctu.nckh.foodrecommendation.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

/**
 * Cấu hình kết nối tới microservice food-ai-service.
 */
@Data
@Component
@ConfigurationProperties(prefix = "app.ai")
public class AiServiceProperties {
    private String baseUrl = "http://127.0.0.1:8000";
    private String visionEndpoint = "";
    private String visionProvider = "food_ai_service";
    private String apiKey = "";
    private int timeoutSeconds = 60;
}
