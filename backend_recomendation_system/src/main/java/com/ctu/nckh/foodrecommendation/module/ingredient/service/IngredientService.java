package com.ctu.nckh.foodrecommendation.module.ingredient.service;

import com.ctu.nckh.foodrecommendation.common.dto.PaginatedResponse;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.CreateIngredientRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.UpdateIngredientRequest;

import java.util.List;
import java.util.Map;

/**
 * Interface nghiệp vụ tìm kiếm, lọc theo danh mục, lấy ngẫu nhiên/phổ biến và CRUD nguyên liệu.
 */
public interface IngredientService {
    PaginatedResponse<IngredientDTO> getAllIngredients(int page, int perPage, String categoryId, Boolean isPopular, String search);
    IngredientDTO getIngredientById(String ingredientId);
    List<IngredientDTO> getPopularIngredients(int limit);
    List<IngredientDTO> getRandomIngredients(int limit, String categoryId, boolean datasetOnly);
    List<IngredientDTO> getIngredientsByCategory(String categoryId, Integer limit);
    IngredientDTO createIngredient(CreateIngredientRequest request);
    IngredientDTO updateIngredient(String ingredientId, UpdateIngredientRequest request);
    Map<String, String> deleteIngredient(String ingredientId);
    List<IngredientDTO> bulkCreateIngredients(List<CreateIngredientRequest> requests);
    Map<String, IngredientDTO> getNormalizedIngredientLookup();
}
