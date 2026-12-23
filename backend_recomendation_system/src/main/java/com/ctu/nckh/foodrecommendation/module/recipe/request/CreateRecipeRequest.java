package com.ctu.nckh.foodrecommendation.module.recipe.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.util.List;

/**
 * Payload tạo mới công thức món ăn kèm danh sách nguyên liệu và các bước nấu.
 */
@Data
public class CreateRecipeRequest {
    @NotBlank(message = "Missing required field: name")
    private String name;

    @NotBlank(message = "Missing required field: description")
    private String description;

    @NotBlank(message = "Missing required field: image_url")
    private String imageUrl;

    @NotNull(message = "Missing required field: cook_time_minutes")
    private Integer cookTimeMinutes;

    @NotBlank(message = "Missing required field: difficulty")
    private String difficulty;

    private Integer servings = 2;
    private String cuisineType;
    private List<String> dietTags;
    private String source;
    private Boolean isFeatured = false;
    private List<RecipeIngredientItemRequest> ingredients;
    private List<RecipeStepItemRequest> steps;
}
