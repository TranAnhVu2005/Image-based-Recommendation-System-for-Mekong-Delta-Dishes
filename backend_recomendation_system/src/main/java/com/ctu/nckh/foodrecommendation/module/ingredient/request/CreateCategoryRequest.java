package com.ctu.nckh.foodrecommendation.module.ingredient.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

/**
 * Payload tạo mới danh mục nguyên liệu.
 */
@Data
public class CreateCategoryRequest {
    @NotBlank(message = "Missing required field: slug")
    @Size(max = 50)
    private String slug;

    @NotBlank(message = "Missing required field: name")
    @Size(max = 100)
    private String name;

    @Size(max = 10)
    private String icon;

    private Integer sortOrder = 0;
}
