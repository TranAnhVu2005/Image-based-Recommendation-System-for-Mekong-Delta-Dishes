package com.ctu.nckh.foodrecommendation.entity;

import com.ctu.nckh.foodrecommendation.common.converter.JsonStringListConverter;
import com.ctu.nckh.foodrecommendation.entity.base.BaseCreatedUpdatedEntity;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Convert;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.util.ArrayList;
import java.util.List;

/**
 * Công thức món ăn (bảng recipes).
 */
@Getter
@Setter
@Entity
@Table(name = "recipes")
public class Recipe extends BaseCreatedUpdatedEntity {

    @Column(length = 200, nullable = false)
    private String name;

    @Column(columnDefinition = "text", nullable = false)
    private String description;

    @Column(name = "image_url", columnDefinition = "text", nullable = false)
    private String imageUrl;

    @Column(name = "cook_time_minutes", nullable = false)
    private Integer cookTimeMinutes;

    @Column(length = 20, nullable = false)
    private String difficulty;

    @Column(nullable = false)
    private Integer servings = 2;

    @Column(name = "cuisine_type", length = 50)
    private String cuisineType;

    @Convert(converter = JsonStringListConverter.class)
    @Column(name = "diet_tags", columnDefinition = "longtext")
    private List<String> dietTags = new ArrayList<>();

    @Column(columnDefinition = "text")
    private String source;

    @Column(name = "is_featured")
    private Boolean isFeatured = false;

    @Column(name = "total_favorites")
    private Integer totalFavorites = 0;

    @Column(name = "total_views")
    private Integer totalViews = 0;

    @OneToMany(mappedBy = "recipe", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.LAZY)
    @OrderBy("sortOrder ASC")
    private List<RecipeIngredient> recipeIngredients = new ArrayList<>();

    @OneToMany(mappedBy = "recipe", cascade = CascadeType.ALL, orphanRemoval = true, fetch = FetchType.LAZY)
    @OrderBy("stepNumber ASC")
    private List<RecipeStep> steps = new ArrayList<>();
}
