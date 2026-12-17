package com.ctu.nckh.foodrecommendation.module.ingredient.service;

import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.config.CacheConfig;
import com.ctu.nckh.foodrecommendation.entity.IngredientCategory;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.CategoryDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.mapper.IngredientMapper;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.CreateCategoryRequest;
import com.ctu.nckh.foodrecommendation.module.ingredient.request.UpdateCategoryRequest;
import com.ctu.nckh.foodrecommendation.repository.IngredientCategoryRepository;
import com.ctu.nckh.foodrecommendation.repository.IngredientRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;

/**
 * Nghiệp vụ quản lý danh mục nguyên liệu.
 */
@Service
@RequiredArgsConstructor
public class CategoryServiceImpl implements CategoryService {

    private final IngredientCategoryRepository categoryRepository;
    private final IngredientRepository ingredientRepository;
    private final IngredientMapper ingredientMapper;

    @Override
    @Cacheable(value = CacheConfig.CACHE_CATEGORIES)
    public List<CategoryDTO> getAllCategories() {
        return categoryRepository.findAllByOrderBySortOrderAsc()
                .stream()
                .map(ingredientMapper::toCategoryDto)
                .toList();
    }

    @Override
    public CategoryDTO getCategoryById(String categoryId) {
        IngredientCategory cat = categoryRepository.findById(categoryId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Category not found"));
        return ingredientMapper.toCategoryDto(cat);
    }

    @Override
    public CategoryDTO getCategoryBySlug(String slug) {
        IngredientCategory cat = categoryRepository.findBySlug(slug)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Category not found"));
        return ingredientMapper.toCategoryDto(cat);
    }

    @Override
    @Transactional
    @CacheEvict(value = {CacheConfig.CACHE_CATEGORIES, CacheConfig.CACHE_INGREDIENT_LOOKUP}, allEntries = true)
    public CategoryDTO createCategory(CreateCategoryRequest request) {
        if (categoryRepository.existsBySlug(request.getSlug())) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Category with slug '" + request.getSlug() + "' already exists");
        }
        IngredientCategory entity = new IngredientCategory();
        entity.setSlug(request.getSlug().trim());
        entity.setName(request.getName().trim());
        entity.setIcon(request.getIcon());
        entity.setSortOrder(request.getSortOrder() != null ? request.getSortOrder() : 0);

        return ingredientMapper.toCategoryDto(categoryRepository.save(entity));
    }

    @Override
    @Transactional
    @CacheEvict(value = {CacheConfig.CACHE_CATEGORIES, CacheConfig.CACHE_INGREDIENT_LOOKUP}, allEntries = true)
    public CategoryDTO updateCategory(String categoryId, UpdateCategoryRequest request) {
        IngredientCategory entity = categoryRepository.findById(categoryId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Category '" + categoryId + "' not found"));

        if (request.getSlug() != null) entity.setSlug(request.getSlug().trim());
        if (request.getName() != null) entity.setName(request.getName().trim());
        if (request.getIcon() != null) entity.setIcon(request.getIcon());
        if (request.getSortOrder() != null) entity.setSortOrder(request.getSortOrder());

        return ingredientMapper.toCategoryDto(categoryRepository.save(entity));
    }

    @Override
    @Transactional
    @CacheEvict(value = {CacheConfig.CACHE_CATEGORIES, CacheConfig.CACHE_INGREDIENT_LOOKUP}, allEntries = true)
    public Map<String, String> deleteCategory(String categoryId) {
        IngredientCategory entity = categoryRepository.findById(categoryId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Category '" + categoryId + "' not found"));

        if (ingredientRepository.countByCategoryId(categoryId) > 0) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Cannot delete category '" + entity.getName() + "' - it has ingredients");
        }

        categoryRepository.delete(entity);
        return Map.of("message", "Category '" + entity.getName() + "' deleted successfully");
    }
}
