package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.RecipeStep;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

/**
 * JPA Repository thao tác bảng `recipe_steps` (các bước chế biến theo thứ tự `step_number`).
 */
public interface RecipeStepRepository extends JpaRepository<RecipeStep, String> {

    List<RecipeStep> findByRecipeIdOrderByStepNumberAsc(String recipeId);

    Optional<RecipeStep> findByIdAndRecipeId(String id, String recipeId);

    long countByRecipeId(String recipeId);

    void deleteByRecipeId(String recipeId);
}
