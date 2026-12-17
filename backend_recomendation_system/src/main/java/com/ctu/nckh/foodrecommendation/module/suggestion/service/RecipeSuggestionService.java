package com.ctu.nckh.foodrecommendation.module.suggestion.service;

import java.util.List;
import java.util.Map;

public interface RecipeSuggestionService {
    Map<String, Object> generateRecipeSuggestion(
            List<String> userIngredients,
            Map<String, Object> preferences,
            Integer limitRecipes
    );

    Map<String, Object> getRecipeDetail(String recipeId);

    Map<String, Object> getHealthStatus();
}
