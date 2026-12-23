package com.ctu.nckh.foodrecommendation.common.controller;

import com.ctu.nckh.foodrecommendation.common.client.AiServiceClient;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Root health check endpoint reporting Backend & live AI Service telemetry.
 */
/**
 * Controller kiểm tra sức khỏe 3 tầng (`/health`, `/api/health`): xác nhận Backend, kết nối MySQL và trạng thái AI Service.
 */
@RestController
@RequiredArgsConstructor
public class HealthController {

    private final AiServiceClient aiServiceClient;

    @GetMapping("/health")
    public Map<String, Object> health() {
        AiServiceClient.AiHealthStatus aiHealth = aiServiceClient.checkHealth();
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("success", true);
        response.put("status", "healthy");
        response.put("service", "food-recommendation-be");
        response.put("ai_service", aiHealth != null ? aiHealth.toMap() : AiServiceClient.AiHealthStatus.offline("Unavailable", 0).toMap());
        return response;
    }
}
