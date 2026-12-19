package com.ctu.nckh.foodrecommendation.repository;

import com.ctu.nckh.foodrecommendation.entity.Ingredient;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

/**
 * Repository JPA truy vấn bảng {@code ingredients} (tìm theo tên, danh mục, phổ biến và phân trang).
 */
public interface IngredientRepository extends JpaRepository<Ingredient, String> {

    Optional<Ingredient> findByName(String name);

    boolean existsByName(String name);

    long countByCategoryId(String categoryId);

    List<Ingredient> findByIsPopularTrue(Pageable pageable);

    List<Ingredient> findByCategoryIdOrderByNameAsc(String categoryId);

    List<Ingredient> findByCategoryIdOrderByNameAsc(String categoryId, Pageable pageable);

    @Query("""
            SELECT i FROM Ingredient i
            WHERE (:categoryId IS NULL OR i.category.id = :categoryId)
              AND (:isPopular IS NULL OR i.isPopular = :isPopular)
              AND (:search IS NULL OR LOWER(i.name) LIKE LOWER(CONCAT('%', :search, '%'))
                   OR LOWER(CAST(i.aliases AS string)) LIKE LOWER(CONCAT('%', :search, '%')))
            """)
    Page<Ingredient> searchIngredients(
            @Param("categoryId") String categoryId,
            @Param("isPopular") Boolean isPopular,
            @Param("search") String search,
            Pageable pageable
    );

    @Query(value = "SELECT * FROM ingredients WHERE (:categoryId IS NULL OR category_id = :categoryId) ORDER BY RAND() LIMIT :limit", nativeQuery = true)
    List<Ingredient> findRandomIngredients(@Param("categoryId") String categoryId, @Param("limit") int limit);
}
