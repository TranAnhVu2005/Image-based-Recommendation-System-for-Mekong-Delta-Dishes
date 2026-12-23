package com.ctu.nckh.foodrecommendation.module.ingredient.service;

import com.ctu.nckh.foodrecommendation.module.ingredient.dto.CategoryDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.CreateCategoryRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.UpdateCategoryRequest;

import java.util.List;
import java.util.Map;

/**
 * Interface nghiệp vụ CRUD cho danh mục nguyên liệu.
 */
public interface CategoryService {
    List<CategoryDTO> getAllCategories();
    CategoryDTO getCategoryById(String categoryId);
    CategoryDTO getCategoryBySlug(String slug);
    CategoryDTO createCategory(CreateCategoryRequest request);
    CategoryDTO updateCategory(String categoryId, UpdateCategoryRequest request);
    Map<String, String> deleteCategory(String categoryId);
}
