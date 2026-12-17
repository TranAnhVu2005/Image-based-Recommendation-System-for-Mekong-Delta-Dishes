package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.PantryItem;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface PantryItemRepository extends JpaRepository<PantryItem, String> {

    List<PantryItem> findByUserIdOrderByCreatedAtDesc(String userId);

    Optional<PantryItem> findByIdAndUserId(String id, String userId);

    /**
     * Dùng native SELECT ... FOR UPDATE thay cho @Lock JPQL để tương thích cả MySQL 8+ và MariaDB.
     */
    @Query(value = "SELECT * FROM pantry_items WHERE user_id = :userId AND ingredient_id = :ingredientId FOR UPDATE", nativeQuery = true)
    Optional<PantryItem> findForUpdateByUserIdAndIngredientId(
            @Param("userId") String userId,
            @Param("ingredientId") String ingredientId
    );
}
