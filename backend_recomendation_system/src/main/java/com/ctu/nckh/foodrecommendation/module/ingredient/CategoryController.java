package com.ctu.nckh.foodrecommendation.module.ingredient;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.CategoryDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.CreateCategoryRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.UpdateCategoryRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.service.CategoryService;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controller REST quản lý 5 danh mục nguyên liệu thực phẩm (sắp xếp theo {@code sort_order}).
 */
@RestController
@RequestMapping("/api/categories")
@RequiredArgsConstructor
@Tag(name = "Categories", description = "Ingredient category management endpoints")
public class CategoryController {

    private final CategoryService categoryService;

    @GetMapping
    public ResponseEntity<ApiResponse<List<CategoryDTO>>> listCategories() {
        return ResponseEntity.ok(ApiResponse.ok(
                categoryService.getAllCategories(),
                "Categories retrieved successfully"
        ));
    }

    @GetMapping("/{categoryId}")
    public ResponseEntity<ApiResponse<CategoryDTO>> getCategory(@PathVariable String categoryId) {
        return ResponseEntity.ok(ApiResponse.ok(
                categoryService.getCategoryById(categoryId),
                "Category retrieved successfully"
        ));
    }

    @GetMapping("/slug/{slug}")
    public ResponseEntity<ApiResponse<CategoryDTO>> getCategoryBySlug(@PathVariable String slug) {
        return ResponseEntity.ok(ApiResponse.ok(
                categoryService.getCategoryBySlug(slug),
                "Category retrieved successfully"
        ));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<CategoryDTO>> createCategory(@Valid @RequestBody CreateCategoryRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(categoryService.createCategory(request), "Category created successfully"));
    }

    @PutMapping("/{categoryId}")
    public ResponseEntity<ApiResponse<CategoryDTO>> updateCategory(
            @PathVariable String categoryId,
            @RequestBody UpdateCategoryRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(
                categoryService.updateCategory(categoryId, request),
                "Category updated successfully"
        ));
    }

    @DeleteMapping("/{categoryId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deleteCategory(@PathVariable String categoryId) {
        return ResponseEntity.ok(ApiResponse.ok(
                categoryService.deleteCategory(categoryId),
                "Category deleted successfully"
        ));
    }
}
