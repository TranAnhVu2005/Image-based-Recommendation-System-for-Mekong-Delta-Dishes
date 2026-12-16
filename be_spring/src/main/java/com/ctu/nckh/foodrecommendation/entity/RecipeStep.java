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
 * Các bước nấu ăn của công thức (bảng recipe_steps).
 */
@Getter
@Setter
@Entity
@Table(name = "recipe_steps")
public class RecipeStep extends BaseEntity {

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "recipe_id", nullable = false)
    private Recipe recipe;

    @Column(name = "step_number", nullable = false)
    private Integer stepNumber;

    @Column(length = 200)
    private String title;

    @Column(columnDefinition = "text", nullable = false)
    private String description;

    @Column(name = "image_url", columnDefinition = "text")
    private String imageUrl;

    @Column(name = "duration_minutes")
    private Integer durationMinutes;

    @Column(columnDefinition = "text")
    private String tip;
}
