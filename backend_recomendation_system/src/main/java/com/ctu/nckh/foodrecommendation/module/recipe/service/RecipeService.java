package com.ctu.nckh.foodrecommendation.module.recipe.service;

import com.ctu.nckh.foodrecommendation.common.dto.PaginatedResponse;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeIngredientDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeStepDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.request.CreateRecipeRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.RecipeIngredientItemRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.RecipeStepItemRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.UpdateRecipeRequest;

import java.util.List;
import java.util.Map;

/**
 * Interface nghiệp vụ tìm kiếm, phân trang, lọc và quản lý kho 96 công thức nấu ăn.
 */
public interface RecipeService {
    PaginatedResponse<RecipeDTO> getAllRecipes(
            int page, int perPage, String search, String difficulty, Boolean isFeatured, String ingredient);
    RecipeDTO getRecipeById(String recipeId, boolean includeIngredients, boolean includeSteps);
    List<RecipeDTO> getRandomRecipes(int limit);
    RecipeDTO createRecipe(CreateRecipeRequest request);
    RecipeDTO updateRecipe(String recipeId, UpdateRecipeRequest request);
    Map<String, String> deleteRecipe(String recipeId);

    List<RecipeIngredientDTO> getRecipeIngredients(String recipeId);
    RecipeIngredientDTO addRecipeIngredient(String recipeId, RecipeIngredientItemRequest request);
    RecipeIngredientDTO updateRecipeIngredient(String recipeId, String recipeIngredientId, RecipeIngredientItemRequest request);
    Map<String, String> deleteRecipeIngredient(String recipeId, String recipeIngredientId);

    List<RecipeStepDTO> getRecipeSteps(String recipeId);
    RecipeStepDTO addRecipeStep(String recipeId, RecipeStepItemRequest request);
    RecipeStepDTO updateRecipeStep(String recipeId, String stepId, RecipeStepItemRequest request);
    Map<String, String> deleteRecipeStep(String recipeId, String stepId);

    List<Map<String, Object>> getRecipesForRagContext();
}
