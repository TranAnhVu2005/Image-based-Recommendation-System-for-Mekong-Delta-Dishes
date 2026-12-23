package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.IngredientCategory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

/**
 * JPA Repository thao tác bảng `ingredient_categories` (5 danh mục nguyên liệu).
 */
public interface IngredientCategoryRepository extends JpaRepository<IngredientCategory, String> {

    List<IngredientCategory> findAllByOrderBySortOrderAsc();

    Optional<IngredientCategory> findBySlug(String slug);

    boolean existsBySlug(String slug);
}
