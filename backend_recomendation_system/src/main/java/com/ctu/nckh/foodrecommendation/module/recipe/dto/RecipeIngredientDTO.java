package com.ctu.nckh.foodrecommendation.module.recipe.dto;

import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * DTO chi tiết một nguyên liệu trong công thức kèm định lượng, đơn vị và cờ tùy chọn.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class RecipeIngredientDTO {
    private String id;
    private String recipeId;
    private String ingredientId;
    private String quantity;
    private String unit;
    private Boolean isOptional;
    private Integer sortOrder;

    @JsonInclude(JsonInclude.Include.NON_NULL)
    private IngredientDTO ingredient;

    @JsonInclude(JsonInclude.Include.NON_NULL)
    private String name;
}
