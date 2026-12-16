package com.ctu.nckh.foodrecommendation.module.pantry.service;

import com.ctu.nckh.foodrecommendation.module.pantry.dto.PantryItemDTO;

import java.util.List;
import java.util.Map;

public interface PantryService {
    List<PantryItemDTO> getPantry(String userId);
    PantryItemDTO addItem(String userId, String ingredientId, String quantity);
    Map<String, String> deleteItem(String userId, String pantryItemId);
}
