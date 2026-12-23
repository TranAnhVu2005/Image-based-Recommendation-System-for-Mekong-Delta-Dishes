package com.ctu.nckh.foodrecommendation.module.recipe.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

/**
 * DTO tổng hợp thông tin công thức món ăn (dùng cho cả danh sách và chi tiết gồm nguyên liệu, các bước nấu).
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class RecipeDTO {
    private String id;
    private String name;
    private String description;
    private String imageUrl;
    private Integer cookTimeMinutes;
    private String difficulty;
    private Integer servings;
    private String cuisineType;
    private List<String> dietTags;
    private String source;
    private Boolean isFeatured;
    private Integer totalFavorites;
    private Integer totalViews;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;

    @JsonInclude(JsonInclude.Include.NON_NULL)
    private List<RecipeIngredientDTO> ingredients;

    @JsonInclude(JsonInclude.Include.NON_NULL)
    private List<RecipeStepDTO> steps;
}
