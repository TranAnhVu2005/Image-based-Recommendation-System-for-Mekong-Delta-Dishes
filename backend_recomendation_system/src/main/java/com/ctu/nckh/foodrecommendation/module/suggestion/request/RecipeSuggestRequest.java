package com.ctu.nckh.foodrecommendation.module.suggestion.request;

import lombok.Data;

import java.util.List;
import java.util.Map;

/**
 * Payload yêu cầu gợi ý công thức nấu ăn từ danh sách nguyên liệu hoặc từ Tủ bếp.
 */
@Data
public class RecipeSuggestRequest {
    private List<String> ingredients;
    private Map<String, Object> preferences;
    private Integer limitRecipes;
}
