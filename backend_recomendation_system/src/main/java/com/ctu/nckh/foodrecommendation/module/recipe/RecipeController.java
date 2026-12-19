package com.ctu.nckh.foodrecommendation.module.recipe;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.common.dto.PaginatedResponse;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeIngredientDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeStepDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.request.CreateRecipeRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.RecipeIngredientItemRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.RecipeStepItemRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.UpdateRecipeRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.service.RecipeService;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controller REST phục vụ tra cứu, lọc phân trang (theo từ khóa, độ khó, nổi bật, nguyên liệu)
 * và quản lý CRUD công thức món ăn cùng nguyên liệu, bước nấu đi kèm.
 */
@RestController
@RequestMapping("/api/recipes")
@RequiredArgsConstructor
@Tag(name = "Recipes", description = "Recipe management endpoints")
public class RecipeController {

    private final RecipeService recipeService;

    @GetMapping
    public ResponseEntity<PaginatedResponse<RecipeDTO>> listRecipes(
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(name = "per_page", defaultValue = "20") int perPage,
            @RequestParam(required = false) String search,
            @RequestParam(required = false) String difficulty,
            @RequestParam(name = "is_featured", required = false) Boolean isFeatured,
            @RequestParam(required = false) String ingredient) {
        return ResponseEntity.ok(
                recipeService.getAllRecipes(page, perPage, search, difficulty, isFeatured, ingredient));
    }

    @GetMapping("/{recipeId}")
    public ResponseEntity<ApiResponse<RecipeDTO>> getRecipe(
            @PathVariable String recipeId,
            @RequestParam(name = "include_ingredients", defaultValue = "true") boolean includeIngredients,
            @RequestParam(name = "include_steps", defaultValue = "true") boolean includeSteps) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.getRecipeById(recipeId, includeIngredients, includeSteps),
                "Recipe retrieved successfully"
        ));
    }

    @GetMapping("/random")
    public ResponseEntity<ApiResponse<List<RecipeDTO>>> getRandomRecipes(
            @RequestParam(defaultValue = "4") int limit) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.getRandomRecipes(limit),
                "Random recipes retrieved successfully"
        ));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<RecipeDTO>> createRecipe(@Valid @RequestBody CreateRecipeRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(recipeService.createRecipe(request), "Recipe created successfully"));
    }

    @PutMapping("/{recipeId}")
    public ResponseEntity<ApiResponse<RecipeDTO>> updateRecipe(
            @PathVariable String recipeId,
            @RequestBody UpdateRecipeRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.updateRecipe(recipeId, request),
                "Recipe updated successfully"
        ));
    }

    @DeleteMapping("/{recipeId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deleteRecipe(@PathVariable String recipeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.deleteRecipe(recipeId),
                "Recipe deleted successfully"
        ));
    }

    @GetMapping("/{recipeId}/ingredients")
    public ResponseEntity<ApiResponse<List<RecipeIngredientDTO>>> listRecipeIngredients(@PathVariable String recipeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.getRecipeIngredients(recipeId),
                "Recipe ingredients retrieved successfully"
        ));
    }

    @PostMapping("/{recipeId}/ingredients")
    public ResponseEntity<ApiResponse<RecipeIngredientDTO>> addRecipeIngredient(
            @PathVariable String recipeId,
            @RequestBody RecipeIngredientItemRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(recipeService.addRecipeIngredient(recipeId, request),
                        "Recipe ingredient added successfully"));
    }

    @PutMapping("/{recipeId}/ingredients/{recipeIngredientId}")
    public ResponseEntity<ApiResponse<RecipeIngredientDTO>> updateRecipeIngredient(
            @PathVariable String recipeId,
            @PathVariable String recipeIngredientId,
            @RequestBody RecipeIngredientItemRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.updateRecipeIngredient(recipeId, recipeIngredientId, request),
                "Recipe ingredient updated successfully"
        ));
    }

    @DeleteMapping("/{recipeId}/ingredients/{recipeIngredientId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deleteRecipeIngredient(
            @PathVariable String recipeId,
            @PathVariable String recipeIngredientId) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.deleteRecipeIngredient(recipeId, recipeIngredientId),
                "Recipe ingredient deleted successfully"
        ));
    }

    @GetMapping("/{recipeId}/steps")
    public ResponseEntity<ApiResponse<List<RecipeStepDTO>>> listRecipeSteps(@PathVariable String recipeId) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.getRecipeSteps(recipeId),
                "Recipe steps retrieved successfully"
        ));
    }

    @PostMapping("/{recipeId}/steps")
    public ResponseEntity<ApiResponse<RecipeStepDTO>> addRecipeStep(
            @PathVariable String recipeId,
            @RequestBody RecipeStepItemRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(recipeService.addRecipeStep(recipeId, request),
                        "Recipe step added successfully"));
    }

    @PutMapping("/{recipeId}/steps/{stepId}")
    public ResponseEntity<ApiResponse<RecipeStepDTO>> updateRecipeStep(
            @PathVariable String recipeId,
            @PathVariable String stepId,
            @RequestBody RecipeStepItemRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.updateRecipeStep(recipeId, stepId, request),
                "Recipe step updated successfully"
        ));
    }

    @DeleteMapping("/{recipeId}/steps/{stepId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deleteRecipeStep(
            @PathVariable String recipeId,
            @PathVariable String stepId) {
        return ResponseEntity.ok(ApiResponse.ok(
                recipeService.deleteRecipeStep(recipeId, stepId),
                "Recipe step deleted successfully"
        ));
    }
}
