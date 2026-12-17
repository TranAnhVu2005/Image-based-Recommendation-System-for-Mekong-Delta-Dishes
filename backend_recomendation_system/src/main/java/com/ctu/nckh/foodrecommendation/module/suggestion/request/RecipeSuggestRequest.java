package com.ctu.nckh.foodrecommendation.module.suggestion.request;

import lombok.Data;

import java.util.List;
import java.util.Map;

@Data
public class RecipeSuggestRequest {
    private List<String> ingredients;
    private Map<String, Object> preferences;
    private Integer limitRecipes;
}
