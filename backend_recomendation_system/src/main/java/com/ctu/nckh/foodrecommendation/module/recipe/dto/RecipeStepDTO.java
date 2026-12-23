package com.ctu.nckh.foodrecommendation.module.recipe.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * DTO biểu diễn một bước hướng dẫn nấu ăn (số thứ tự, tiêu đề, mô tả, thời gian, mẹo nhỏ).
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class RecipeStepDTO {
    private String id;
    private String recipeId;
    private Integer stepNumber;
    private String title;
    private String description;
    private String imageUrl;
    private Integer durationMinutes;
    private String tip;
}
