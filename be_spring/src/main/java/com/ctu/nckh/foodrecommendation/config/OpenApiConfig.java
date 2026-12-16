package com.ctu.nckh.foodrecommendation.config;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Cấu hình OpenAPI / Swagger UI tại /swagger/ và /apispec.json.
 */
@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI foodRecommendationOpenApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("Ingredient & Recipe API")
                        .description("API documentation for TSV2026-122 (Spring Boot Modular Monolith)")
                        .version("1.0.0"));
    }
}
