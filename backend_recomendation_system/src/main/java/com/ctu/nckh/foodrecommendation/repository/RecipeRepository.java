package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.Recipe;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

/**
 * Repository JPA truy vấn bảng {@code recipes}, hỗ trợ lọc kết hợp theo từ khóa, độ khó, nổi bật và tên nguyên liệu.
 */
public interface RecipeRepository extends JpaRepository<Recipe, String> {

    @Query(
            value = """
                    SELECT DISTINCT r FROM Recipe r
                    LEFT JOIN r.recipeIngredients ri
                    LEFT JOIN ri.ingredient i
                    WHERE (:search IS NULL OR LOWER(r.name) LIKE LOWER(CONCAT('%', :search, '%')))
                      AND (:difficulty IS NULL OR LOWER(r.difficulty) = LOWER(:difficulty))
                      AND (:isFeatured IS NULL OR r.isFeatured = :isFeatured)
                      AND (:ingredient IS NULL OR LOWER(i.name) LIKE LOWER(CONCAT('%', :ingredient, '%')))
                    """,
            countQuery = """
                    SELECT COUNT(DISTINCT r.id) FROM Recipe r
                    LEFT JOIN r.recipeIngredients ri
                    LEFT JOIN ri.ingredient i
                    WHERE (:search IS NULL OR LOWER(r.name) LIKE LOWER(CONCAT('%', :search, '%')))
                      AND (:difficulty IS NULL OR LOWER(r.difficulty) = LOWER(:difficulty))
                      AND (:isFeatured IS NULL OR r.isFeatured = :isFeatured)
                      AND (:ingredient IS NULL OR LOWER(i.name) LIKE LOWER(CONCAT('%', :ingredient, '%')))
                    """
    )
    Page<Recipe> searchRecipes(
            @Param("search") String search,
            @Param("difficulty") String difficulty,
            @Param("isFeatured") Boolean isFeatured,
            @Param("ingredient") String ingredient,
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
