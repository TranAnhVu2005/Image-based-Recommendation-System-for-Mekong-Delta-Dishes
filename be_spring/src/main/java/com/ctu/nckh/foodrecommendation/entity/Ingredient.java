package com.ctu.nckh.foodrecommendation.entity;

import com.ctu.nckh.foodrecommendation.common.converter.JsonStringListConverter;
import com.ctu.nckh.foodrecommendation.entity.base.BaseCreatedEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Convert;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.util.ArrayList;
import java.util.List;

/**
 * Nguyên liệu master (bảng ingredients).
 */
@Getter
@Setter
@Entity
@Table(name = "ingredients")
public class Ingredient extends BaseCreatedEntity {

    @Column(length = 100, unique = true, nullable = false)
    private String name;

    @Column(length = 10, nullable = false)
    private String icon;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "category_id", nullable = false)
    private IngredientCategory category;

    @Column(name = "image_url", columnDefinition = "text")
    private String imageUrl;

    @Column(name = "is_popular")
    private Boolean isPopular = false;

    @Convert(converter = JsonStringListConverter.class)
    @Column(columnDefinition = "longtext")
    private List<String> aliases = new ArrayList<>();
}
