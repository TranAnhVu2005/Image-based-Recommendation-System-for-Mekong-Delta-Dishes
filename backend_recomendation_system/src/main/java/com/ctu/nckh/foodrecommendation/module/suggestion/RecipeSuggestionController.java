package com.ctu.nckh.foodrecommendation.module.suggestion;

import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.module.suggestion.request.RecipeSuggestRequest;
import com.ctu.nckh.foodrecommendation.module.suggestion.service.RecipeSuggestionService;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Controller REST gợi ý món ăn theo danh sách nguyên liệu sẵn có.
 * Giữ nguyên envelope tương thích cho Flutter app ({@code success}, {@code data}, {@code error/message})
 * và tự động dự phòng xếp hạng trên DB nếu AI Service tạm thời không phản hồi.
 */
@RestController
@RequestMapping("/api/recipe")
@RequiredArgsConstructor
@Tag(name = "Recipe Suggestion", description = "AI-powered and DB-fallback recipe suggestion endpoints")
public class RecipeSuggestionController {

    private final RecipeSuggestionService suggestionService;

    @PostMapping("/suggest")
    public ResponseEntity<Map<String, Object>> suggestRecipe(@RequestBody(required = false) RecipeSuggestRequest request) {
        if (request == null) {
            return errorPayload(HttpStatus.BAD_REQUEST, "Request body is required");
        }
        if (request.getIngredients() == null || request.getIngredients().isEmpty()) {
            return errorPayload(HttpStatus.BAD_REQUEST, "Field 'ingredients' is required and must be a non-empty array");
        }

        try {
            Map<String, Object> result = suggestionService.generateRecipeSuggestion(
                    request.getIngredients(),
                    request.getPreferences(),
                    request.getLimitRecipes()
            );
            Map<String, Object> body = new LinkedHashMap<>();
            body.put("success", true);
            body.put("data", result);
            return ResponseEntity.ok(body);
        } catch (AppException ex) {
            return errorPayload(ex.getErrorCode().getStatus(), ex.getMessage());
        }
    }

    @GetMapping("/detail/{recipeId}")
    public ResponseEntity<Map<String, Object>> getRecipeDetail(@PathVariable String recipeId) {
        Map<String, Object> recipe = suggestionService.getRecipeDetail(recipeId);
        if (recipe == null) {
            return errorPayload(HttpStatus.NOT_FOUND, "Recipe not found");
        }
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("success", true);
        body.put("data", recipe);
        return ResponseEntity.ok(body);
    }

    @GetMapping("/health")
    public ResponseEntity<Map<String, Object>> healthCheck() {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("success", true);
        body.put("service_status", suggestionService.getHealthStatus());
        return ResponseEntity.ok(body);
    }

    private ResponseEntity<Map<String, Object>> errorPayload(HttpStatus status, String message) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("success", false);
        body.put("error", message);
        body.put("message", message);
        return ResponseEntity.status(status).body(body);
    }
}
