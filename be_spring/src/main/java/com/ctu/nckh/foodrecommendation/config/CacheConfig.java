package com.ctu.nckh.foodrecommendation.config;

import com.github.benmanes.caffeine.cache.Caffeine;
import org.springframework.cache.CacheManager;
import org.springframework.cache.caffeine.CaffeineCacheManager;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Duration;

/**
 * Cấu hình Caffeine Cache cho tra cứu nguyên liệu, danh mục và ngữ cảnh công thức RAG.
 */
@Configuration
public class CacheConfig {

    public static final String CACHE_INGREDIENT_LOOKUP = "ingredientLookup";
    public static final String CACHE_CATEGORIES = "categories";
    public static final String CACHE_RECIPES_RAG = "recipesForRag";

    @Bean
    public CacheManager cacheManager() {
        CaffeineCacheManager manager = new CaffeineCacheManager(
                CACHE_INGREDIENT_LOOKUP,
                CACHE_CATEGORIES,
                CACHE_RECIPES_RAG
        );
        manager.setCaffeine(Caffeine.newBuilder()
                .maximumSize(200)
                .expireAfterWrite(Duration.ofMinutes(15)));
        return manager;
    }
}
