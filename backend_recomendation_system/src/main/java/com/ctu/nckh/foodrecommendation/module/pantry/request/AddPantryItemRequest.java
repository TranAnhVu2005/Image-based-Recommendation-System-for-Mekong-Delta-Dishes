package com.ctu.nckh.foodrecommendation.module.pantry.request;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Payload thêm hoặc cập nhật định lượng nguyên liệu trong Tủ bếp cá nhân.
 */
@Data
public class AddPantryItemRequest {
    @NotBlank(message = "Missing required field: ingredient_id")
    private String ingredientId;

    @NotBlank(message = "Missing required field: quantity")
    private String quantity;
}
