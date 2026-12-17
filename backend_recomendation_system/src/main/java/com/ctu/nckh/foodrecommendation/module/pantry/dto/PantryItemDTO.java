package com.ctu.nckh.foodrecommendation.module.pantry.dto;

import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class PantryItemDTO {
    private String id;
    private String userId;
    private String ingredientId;
    private String quantity;
    private IngredientDTO ingredient;
    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
}
