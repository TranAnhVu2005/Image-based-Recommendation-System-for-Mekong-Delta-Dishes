package com.ctu.nckh.foodrecommendation.entity;

import com.ctu.nckh.foodrecommendation.entity.base.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

/**
 * Danh mục nguyên liệu (bảng ingredient_categories).
 */
@Getter
@Setter
@Entity
@Table(name = "ingredient_categories")
public class IngredientCategory extends BaseEntity {

    @Column(length = 50, unique = true, nullable = false)
    private String slug;

    @Column(length = 100, nullable = false)
    private String name;

    @Column(length = 10)
    private String icon;

    @Column(name = "sort_order")
    private Integer sortOrder = 0;
}
