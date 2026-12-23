package com.ctu.nckh.foodrecommendation.module.ingredient.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * DTO biểu diễn danh mục nguyên liệu (Thịt cá, Trứng sữa, Rau củ, Tinh bột, Gia vị).
 */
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
