package com.ctu.nckh.foodrecommendation.module.suggestion.service;

import java.util.List;
import java.util.Map;

/**
 * Interface gợi ý công thức nấu ăn (ưu tiên AI Service RAG, tự động dự phòng DB matching khi AI Service offline).
 */
public interface RecipeSuggestionService {
    Map<String, Object> generateRecipeSuggestion(
            List<String> userIngredients,
            Map<String, Object> preferences,
            Integer limitRecipes
    );

    Map<String, Object> getRecipeDetail(String recipeId);

    Map<String, Object> getHealthStatus();
}
