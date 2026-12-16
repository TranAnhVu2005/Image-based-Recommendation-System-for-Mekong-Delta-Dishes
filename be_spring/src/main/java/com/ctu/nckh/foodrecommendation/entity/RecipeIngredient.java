package com.ctu.nckh.foodrecommendation.entity;

import com.ctu.nckh.foodrecommendation.entity.base.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

/**
 * Liên kết nguyên liệu trong công thức (bảng recipe_ingredients).
 */
@Getter
@Setter
@Entity
@Table(name = "recipe_ingredients")
public class RecipeIngredient extends BaseEntity {

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "recipe_id", nullable = false)
    private Recipe recipe;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "ingredient_id")
    private Ingredient ingredient;

    @Column(length = 50)
    private String quantity = "";

    @Column(length = 50)
    private String unit = "";

    @Column(name = "is_optional")
    private Boolean isOptional = false;

    @Column(name = "sort_order")
    private Integer sortOrder = 0;
}
