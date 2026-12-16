package com.ctu.nckh.foodrecommendation.module.scan.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ScanSessionDTO {
    private String id;
    private String userId;
    private String imageName;
    private String visionProvider;
    private List<Map<String, Object>> rawDetections;
    private List<Map<String, Object>> ingredients;
    private List<String> matchedIngredientNames;
    private Map<String, Object> aiSuggestion;
    private Map<String, Object> recipeSuggestion;
    private LocalDateTime createdAt;
}
