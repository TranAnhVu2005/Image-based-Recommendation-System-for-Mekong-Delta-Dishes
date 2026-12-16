package com.ctu.nckh.foodrecommendation;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.cache.annotation.EnableCaching;

/**
 * Điểm khởi chạy ứng dụng Spring Boot Modular Monolith (TSV2026-122).
 */
@SpringBootApplication
@EnableCaching
public class FoodRecommendationApplication {

    public static void main(String[] args) {
        SpringApplication.run(FoodRecommendationApplication.class, args);
    }
}
