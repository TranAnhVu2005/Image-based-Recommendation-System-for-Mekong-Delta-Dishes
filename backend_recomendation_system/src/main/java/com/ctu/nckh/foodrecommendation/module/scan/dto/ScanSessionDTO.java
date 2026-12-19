package com.ctu.nckh.foodrecommendation.module.scan.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

/**
 * DTO kết quả phiên quét ảnh trả về cho Frontend (gồm metadata mô hình, kích thước ảnh,
 * danh sách nguyên liệu nhận diện kèm bbox và món ăn gợi ý).
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ScanSessionDTO {
    private String id;
    private String userId;
    private String imageName;
    private String visionProvider;
    private String modelName;
    private Double inferenceTimeMs;
    private Map<String, Integer> imageSize;
    private List<Map<String, Object>> rawDetections;
    private List<Map<String, Object>> ingredients;
    private List<String> matchedIngredientNames;
    private Map<String, Object> aiSuggestion;
    private Map<String, Object> recipeSuggestion;
    private LocalDateTime createdAt;

    public ScanSessionDTO(
            String id,
            String userId,
            String imageName,
            String visionProvider,
            List<Map<String, Object>> rawDetections,
            List<Map<String, Object>> ingredients,
            List<String> matchedIngredientNames,
            Map<String, Object> aiSuggestion,
            Map<String, Object> recipeSuggestion,
            LocalDateTime createdAt
    ) {
        this(
                id,
                userId,
                imageName,
                visionProvider,
                visionProvider,
                null,
                null,
                rawDetections,
                ingredients,
                matchedIngredientNames,
                aiSuggestion,
                recipeSuggestion,
                createdAt
        );
    }
}
