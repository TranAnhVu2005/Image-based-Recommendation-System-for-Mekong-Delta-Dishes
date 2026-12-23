package com.ctu.nckh.foodrecommendation.module.recipe.request;

import lombok.Data;

import java.util.List;

/**
 * Payload cập nhật thông tin, nguyên liệu hoặc các bước của công thức hiện có.
 */
@Data
public class UpdateRecipeRequest {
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
    private List<RecipeIngredientItemRequest> ingredients;
    private List<RecipeStepItemRequest> steps;
}
