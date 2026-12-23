package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.RecipeIngredient;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

/**
 * JPA Repository thao tác bảng nối `recipe_ingredients` giữa công thức và nguyên liệu.
 */
public interface RecipeIngredientRepository extends JpaRepository<RecipeIngredient, String> {

    List<RecipeIngredient> findByRecipeIdOrderBySortOrderAsc(String recipeId);

    Optional<RecipeIngredient> findByIdAndRecipeId(String id, String recipeId);

    void deleteByRecipeId(String recipeId);
}
