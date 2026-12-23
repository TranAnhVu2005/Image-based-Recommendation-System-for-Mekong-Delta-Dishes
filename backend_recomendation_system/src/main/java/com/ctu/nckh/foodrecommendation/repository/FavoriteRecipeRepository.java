package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.FavoriteRecipe;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

/**
 * JPA Repository thao tác bảng `favorite_recipes` (lưu/xóa/kiểm tra món yêu thích theo `user_id`).
 */
public interface FavoriteRecipeRepository extends JpaRepository<FavoriteRecipe, String> {

    @Query("""
            SELECT f FROM FavoriteRecipe f
            JOIN FETCH f.recipe r
            WHERE f.userId = :userId
            ORDER BY f.createdAt DESC
            """)
    List<FavoriteRecipe> findAllByUserIdWithRecipe(@Param("userId") String userId);

    Optional<FavoriteRecipe> findByUserIdAndRecipeId(String userId, String recipeId);

    long countByRecipeId(String recipeId);
}
