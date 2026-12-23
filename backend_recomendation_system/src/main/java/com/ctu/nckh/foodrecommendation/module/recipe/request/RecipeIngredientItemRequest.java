package com.ctu.nckh.foodrecommendation.module.recipe.request;

import lombok.Data;

/**
 * Payload con mô tả từng dòng nguyên liệu khi tạo/cập nhật công thức.
 */
@Data
public class RecipeIngredientItemRequest {
    private String ingredientId;
    private String quantity;
    private String unit;
    private String amount; // Deprecated: tương thích ngược với quantity + unit
    private Boolean isOptional = false;
    private Integer sortOrder = 0;
}
