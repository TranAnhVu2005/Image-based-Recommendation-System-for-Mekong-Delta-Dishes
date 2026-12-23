package com.ctu.nckh.foodrecommendation.module.pantry.dto;

import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * DTO biểu diễn một nguyên liệu đang có trong Tủ bếp của người dùng kèm định lượng.
 */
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
