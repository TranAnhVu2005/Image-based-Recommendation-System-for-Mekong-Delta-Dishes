package com.ctu.nckh.foodrecommendation.module.recipe.request;

import lombok.Data;

/**
 * Payload con mô tả từng bước nấu khi tạo/cập nhật công thức.
 */
@Data
public class RecipeStepItemRequest {
    private Integer stepNumber;
    private String title;
    private String description;
    private String imageUrl;
    private Integer durationMinutes;
    private String tip;
}
