package com.ctu.nckh.foodrecommendation.config;

import lombok.Getter;
import lombok.Setter;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

/**
 * Cấu hình JWT (đọc từ biến môi trường {@code JWT_SECRET}, thời hạn thường và khi chọn Ghi nhớ đăng nhập).
 */
@Getter
@Setter
@Component
@ConfigurationProperties(prefix = "app.jwt")
public class JwtProperties {

    private String secret = "bep-que-local-dev-jwt-secret-change-in-production-tsv2026-122";
    private long expirationSeconds = 86_400; // 1 ngày
    private long rememberExpirationSeconds = 2_592_000; // 30 ngày
}
