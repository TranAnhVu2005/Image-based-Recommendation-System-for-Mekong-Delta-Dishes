package com.ctu.nckh.foodrecommendation.entity;

import com.ctu.nckh.foodrecommendation.entity.base.BaseCreatedUpdatedEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.Setter;

/**
 * Tủ lạnh nguyên liệu của người dùng (bảng pantry_items).
 */
@Getter
@Setter
@Entity
@Table(
        name = "pantry_items",
        uniqueConstraints = @UniqueConstraint(
                name = "uq_pantry_user_ingredient",
                columnNames = {"user_id", "ingredient_id"}
        )
)
public class PantryItem extends BaseCreatedUpdatedEntity {

    @Column(name = "user_id", length = 64, nullable = false)
    private String userId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "ingredient_id", nullable = false)
    private Ingredient ingredient;

    @Column(length = 50, nullable = false)
    private String quantity;
}
