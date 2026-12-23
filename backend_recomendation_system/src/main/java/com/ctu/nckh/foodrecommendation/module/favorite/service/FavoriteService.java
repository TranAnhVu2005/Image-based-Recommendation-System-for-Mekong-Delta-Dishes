package com.ctu.nckh.foodrecommendation.module.favorite.service;

import java.util.Map;

/**
 * Interface quản lý danh sách Món yêu thích của từng người dùng lưu trữ bền vững trên MySQL.
 */
public interface FavoriteService {

    Map<String, Object> getFavorites(String userId);

    Map<String, Object> toggleFavorite(String userId, String recipeId);

    Map<String, Object> removeFavorite(String userId, String recipeId);
}
