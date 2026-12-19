package com.ctu.nckh.foodrecommendation.module.ingredient;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.common.dto.PaginatedResponse;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.CreateIngredientRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.UpdateIngredientRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.service.IngredientService;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controller REST tra cứu, lọc phân trang và quản lý danh sách nguyên liệu.
 * Hỗ trợ {@code dataset_only=true} trên endpoint {@code /random} để chỉ lấy 32 lớp thuộc tập huấn luyện RF-DETR.
 */
@RestController
@RequestMapping("/api/ingredients")
@RequiredArgsConstructor
@Tag(name = "Ingredients", description = "Ingredient management endpoints")
public class IngredientController {

    private final IngredientService ingredientService;

    @GetMapping
    public ResponseEntity<PaginatedResponse<IngredientDTO>> listIngredients(
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(name = "per_page", defaultValue = "20") int perPage,
            @RequestParam(name = "category_id", required = false) String categoryId,
            @RequestParam(name = "is_popular", required = false) Boolean isPopular,
            @RequestParam(required = false) String search) {
        return ResponseEntity.ok(ingredientService.getAllIngredients(page, perPage, categoryId, isPopular, search));
    }

    @GetMapping("/{ingredientId}")
    public ResponseEntity<ApiResponse<IngredientDTO>> getIngredient(@PathVariable String ingredientId) {
        return ResponseEntity.ok(ApiResponse.ok(
                ingredientService.getIngredientById(ingredientId),
                "Ingredient retrieved successfully"
        ));
    }

    @GetMapping("/popular")
    public ResponseEntity<ApiResponse<List<IngredientDTO>>> getPopularIngredients(
            @RequestParam(defaultValue = "10") int limit) {
        return ResponseEntity.ok(ApiResponse.ok(
                ingredientService.getPopularIngredients(limit),
                "Popular ingredients retrieved successfully"
        ));
    }

    @GetMapping("/random")
    public ResponseEntity<ApiResponse<List<IngredientDTO>>> getRandomIngredients(
            @RequestParam(defaultValue = "10") int limit,
            @RequestParam(name = "category_id", required = false) String categoryId,
            @RequestParam(name = "dataset_only", defaultValue = "false") boolean datasetOnly) {
        return ResponseEntity.ok(ApiResponse.ok(
                ingredientService.getRandomIngredients(limit, categoryId, datasetOnly),
                "Random ingredients retrieved successfully"
        ));
    }

    @GetMapping("/category/{categoryId}")
    public ResponseEntity<ApiResponse<List<IngredientDTO>>> getIngredientsByCategory(
            @PathVariable String categoryId,
            @RequestParam(required = false) Integer limit) {
        return ResponseEntity.ok(ApiResponse.ok(
                ingredientService.getIngredientsByCategory(categoryId, limit),
                "Ingredients by category retrieved successfully"
        ));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<IngredientDTO>> createIngredient(
            @Valid @RequestBody CreateIngredientRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(ingredientService.createIngredient(request), "Ingredient created successfully"));
    }

    @PutMapping("/{ingredientId}")
    public ResponseEntity<ApiResponse<IngredientDTO>> updateIngredient(
            @PathVariable String ingredientId,
            @RequestBody UpdateIngredientRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                ingredientService.updateIngredient(ingredientId, request),
                "Ingredient updated successfully"
        ));
    }

    @DeleteMapping("/{ingredientId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deleteIngredient(@PathVariable String ingredientId) {
        return ResponseEntity.ok(ApiResponse.ok(
                ingredientService.deleteIngredient(ingredientId),
                "Ingredient deleted successfully"
        ));
    }

    @PostMapping("/bulk/create")
    public ResponseEntity<ApiResponse<List<IngredientDTO>>> bulkCreateIngredients(
            @Valid @RequestBody List<CreateIngredientRequest> requests) {
        List<IngredientDTO> created = ingredientService.bulkCreateIngredients(requests);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(created, created.size() + " ingredients created successfully"));
    }
}
