package com.ctu.nckh.foodrecommendation.entity;

import com.ctu.nckh.foodrecommendation.common.converter.JsonMapListConverter;
import com.ctu.nckh.foodrecommendation.common.converter.JsonObjectMapConverter;
import com.ctu.nckh.foodrecommendation.entity.base.BaseCreatedEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Convert;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Phiên quét ảnh nhận diện nguyên liệu và gợi ý công thức (bảng scan_sessions).
 */
@Getter
@Setter
@Entity
@Table(name = "scan_sessions")
public class ScanSession extends BaseCreatedEntity {

    @Column(name = "user_id", length = 64, nullable = false)
    private String userId;

    @Column(name = "image_name", length = 255, nullable = false)
    private String imageName;

    @Column(name = "vision_provider", length = 50, nullable = false)
    private String visionProvider = "food_ai_service";

    @Convert(converter = JsonMapListConverter.class)
    @Column(name = "raw_detections", columnDefinition = "longtext", nullable = false)
    private List<Map<String, Object>> rawDetections = new ArrayList<>();

    @Convert(converter = JsonMapListConverter.class)
    @Column(name = "matched_ingredients", columnDefinition = "longtext", nullable = false)
    private List<Map<String, Object>> matchedIngredients = new ArrayList<>();

    @Convert(converter = JsonObjectMapConverter.class)
    @Column(name = "ai_suggestion", columnDefinition = "longtext")
    private Map<String, Object> aiSuggestion;

    @Convert(converter = JsonObjectMapConverter.class)
    @Column(name = "recipe_suggestion", columnDefinition = "longtext")
    private Map<String, Object> recipeSuggestion;
}
