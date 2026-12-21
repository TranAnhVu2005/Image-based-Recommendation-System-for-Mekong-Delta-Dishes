package com.ctu.nckh.foodrecommendation.module.favorite.service;

import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.entity.FavoriteRecipe;
import com.ctu.nckh.foodrecommendation.entity.Recipe;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.mapper.RecipeMapper;
import com.ctu.nckh.foodrecommendation.repository.FavoriteRecipeRepository;
import com.ctu.nckh.foodrecommendation.repository.RecipeRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/**
 * Nghiệp vụ lưu và đồng bộ Món yêu thích xuống MySQL ({@code favorite_recipes}),
 * tự động cập nhật bộ đếm {@code recipes.total_favorites}.
 */
@Service
@RequiredArgsConstructor
public class FavoriteServiceImpl implements FavoriteService {

    private final FavoriteRecipeRepository favoriteRecipeRepository;
    private final RecipeRepository recipeRepository;
    private final RecipeMapper recipeMapper;

    @Override
    @Transactional(readOnly = true)
    public Map<String, Object> getFavorites(String userId) {
        List<FavoriteRecipe> rows = favoriteRecipeRepository.findAllByUserIdWithRecipe(userId);
        List<String> recipeIds = rows.stream()
                .map(row -> row.getRecipe().getId())
                .toList();
        List<RecipeDTO> recipes = rows.stream()
                .map(row -> recipeMapper.toDto(row.getRecipe(), false, false))
                .toList();

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("recipe_ids", recipeIds);
        data.put("recipes", recipes);
        data.put("total", recipeIds.size());
        return data;
    }

    @Override
    @Transactional
    public Map<String, Object> toggleFavorite(String userId, String recipeId) {
        Recipe recipe = recipeRepository.findById(recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe not found"));

        Optional<FavoriteRecipe> existingOpt = favoriteRecipeRepository.findByUserIdAndRecipeId(userId, recipeId);
        boolean isFavorite;
        if (existingOpt.isPresent()) {
            favoriteRecipeRepository.delete(existingOpt.get());
            favoriteRecipeRepository.flush();
            isFavorite = false;
        } else {
            FavoriteRecipe fav = new FavoriteRecipe();
            fav.setId(UUID.randomUUID().toString());
            fav.setUserId(userId);
            fav.setRecipe(recipe);
            favoriteRecipeRepository.saveAndFlush(fav);
            isFavorite = true;
        }

        long totalFavorites = favoriteRecipeRepository.countByRecipeId(recipeId);
        recipe.setTotalFavorites((int) totalFavorites);
        recipeRepository.save(recipe);

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("recipe_id", recipeId);
        data.put("is_favorite", isFavorite);
        data.put("total_favorites", totalFavorites);
        return data;
    }

    @Override
    @Transactional
    public Map<String, Object> removeFavorite(String userId, String recipeId) {
        Optional<FavoriteRecipe> existingOpt = favoriteRecipeRepository.findByUserIdAndRecipeId(userId, recipeId);
        existingOpt.ifPresent(fav -> {
            favoriteRecipeRepository.delete(fav);
            favoriteRecipeRepository.flush();
            recipeRepository.findById(recipeId).ifPresent(recipe -> {
                long totalFavorites = favoriteRecipeRepository.countByRecipeId(recipeId);
                recipe.setTotalFavorites((int) totalFavorites);
                recipeRepository.save(recipe);
            });
        });
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("recipe_id", recipeId);
        data.put("removed", existingOpt.isPresent());
        return data;
    }
}
