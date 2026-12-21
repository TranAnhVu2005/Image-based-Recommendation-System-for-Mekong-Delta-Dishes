package com.ctu.nckh.foodrecommendation.module.favorite.service;

import java.util.Map;

public interface FavoriteService {

    Map<String, Object> getFavorites(String userId);

    Map<String, Object> toggleFavorite(String userId, String recipeId);

    Map<String, Object> removeFavorite(String userId, String recipeId);
}
