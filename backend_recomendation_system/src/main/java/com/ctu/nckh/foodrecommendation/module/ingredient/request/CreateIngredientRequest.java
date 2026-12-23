package com.ctu.nckh.foodrecommendation.module.ingredient.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

import java.util.List;

/**
 * Payload tạo mới một nguyên liệu trong kho dữ liệu chuẩn.
 */
@Data
public class CreateIngredientRequest {
    @NotBlank(message = "Missing required field: name")
    @Size(max = 100)
    private String name;

    @NotBlank(message = "Missing required field: icon")
    @Size(max = 10)
    private String icon;

    @NotBlank(message = "Missing required field: category_id")
    private String categoryId;

    private String imageUrl;
    private Boolean isPopular = false;
    private List<String> aliases;
}
