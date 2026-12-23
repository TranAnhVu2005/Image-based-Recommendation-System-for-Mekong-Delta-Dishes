package com.ctu.nckh.foodrecommendation.module.ingredient.request;

import jakarta.validation.constraints.Size;
import lombok.Data;

import java.util.List;

/**
 * Payload cập nhật thông tin nguyên liệu chuẩn.
 */
@Data
public class UpdateIngredientRequest {
    @Size(max = 100)
    private String name;

    @Size(max = 10)
    private String icon;

    private String categoryId;
    private String imageUrl;
    private Boolean isPopular;
    private List<String> aliases;
}
