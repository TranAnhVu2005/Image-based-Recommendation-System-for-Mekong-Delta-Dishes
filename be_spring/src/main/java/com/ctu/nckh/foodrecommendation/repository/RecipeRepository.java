package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.Recipe;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface RecipeRepository extends JpaRepository<Recipe, String> {

    @Query("""
            SELECT r FROM Recipe r
            WHERE (:search IS NULL OR LOWER(r.name) LIKE LOWER(CONCAT('%', :search, '%')))
              AND (:difficulty IS NULL OR r.difficulty = :difficulty)
              AND (:isFeatured IS NULL OR r.isFeatured = :isFeatured)
            """)
    Page<Recipe> searchRecipes(
            @Param("search") String search,
            @Param("difficulty") String difficulty,
            @Param("isFeatured") Boolean isFeatured,
            Pageable pageable
    );

    @Query("""
            SELECT DISTINCT r FROM Recipe r
            JOIN r.recipeIngredients ri
            JOIN ri.ingredient i
            WHERE i.name IN :ingredientNames
            """)
    List<Recipe> findDistinctByIngredientNames(
            @Param("ingredientNames") List<String> ingredientNames,
            Pageable pageable
    );

    @Query(value = "SELECT * FROM recipes ORDER BY RAND() LIMIT :limit", nativeQuery = true)
    List<Recipe> findRandomRecipes(@Param("limit") int limit);
}
