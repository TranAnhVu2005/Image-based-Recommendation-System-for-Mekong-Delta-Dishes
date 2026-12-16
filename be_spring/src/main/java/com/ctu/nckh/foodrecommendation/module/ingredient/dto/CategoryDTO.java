package com.ctu.nckh.foodrecommendation.module.ingredient.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class CategoryDTO {
    private String id;
    private String slug;
    private String name;
    private String icon;
    private Integer sortOrder;
}
