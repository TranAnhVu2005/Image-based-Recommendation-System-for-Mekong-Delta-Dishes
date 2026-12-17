package com.ctu.nckh.foodrecommendation.module.ingredient.request;

import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class UpdateCategoryRequest {
    @Size(max = 50)
    private String slug;

    @Size(max = 100)
    private String name;

    @Size(max = 10)
    private String icon;

    private Integer sortOrder;
}
