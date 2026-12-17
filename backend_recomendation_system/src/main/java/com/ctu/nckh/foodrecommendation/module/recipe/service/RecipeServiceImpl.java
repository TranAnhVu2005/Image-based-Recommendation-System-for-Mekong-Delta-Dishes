package com.ctu.nckh.foodrecommendation.module.recipe.service;

import com.ctu.nckh.foodrecommendation.common.dto.PaginatedResponse;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.common.util.IngredientAmountFormatter;
import com.ctu.nckh.foodrecommendation.common.util.MediaUrlResolver;
import com.ctu.nckh.foodrecommendation.config.CacheConfig;
import com.ctu.nckh.foodrecommendation.config.MediaProperties;
import com.ctu.nckh.foodrecommendation.entity.Ingredient;
import com.ctu.nckh.foodrecommendation.entity.Recipe;
import com.ctu.nckh.foodrecommendation.entity.RecipeIngredient;
import com.ctu.nckh.foodrecommendation.entity.RecipeStep;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeIngredientDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeStepDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.mapper.RecipeMapper;
import com.ctu.nckh.foodrecommendation.module.recipe.request.CreateRecipeRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.RecipeIngredientItemRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.RecipeStepItemRequest;
import com.ctu.nckh.foodrecommendation.module.recipe.request.UpdateRecipeRequest;
import com.ctu.nckh.foodrecommendation.repository.IngredientRepository;
import com.ctu.nckh.foodrecommendation.repository.RecipeIngredientRepository;
import com.ctu.nckh.foodrecommendation.repository.RecipeRepository;
import com.ctu.nckh.foodrecommendation.repository.RecipeStepRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Collections;
import java.util.List;
import java.util.Map;

/**
 * Nghiệp vụ quản lý công thức, nguyên liệu công thức và các bước nấu.
 */
@Service
@RequiredArgsConstructor
public class RecipeServiceImpl implements RecipeService {

    private final RecipeRepository recipeRepository;
    private final RecipeIngredientRepository recipeIngredientRepository;
    private final RecipeStepRepository recipeStepRepository;
    private final IngredientRepository ingredientRepository;
    private final RecipeMapper recipeMapper;
    private final MediaProperties mediaProperties;

    @Override
    public PaginatedResponse<RecipeDTO> getAllRecipes(
            int page, int perPage, String search, String difficulty, Boolean isFeatured, String ingredient) {
        int safePage = Math.max(1, page);
        int safePerPage = (perPage < 1 || perPage > 100) ? 20 : perPage;
        String cleanSearch = (search == null || search.isBlank()) ? null : search.trim();
        String cleanDiff = (difficulty == null || difficulty.isBlank()) ? null : difficulty.trim();
        String cleanIngredient = (ingredient == null || ingredient.isBlank()) ? null : ingredient.trim();

        Page<Recipe> pageData = recipeRepository.searchRecipes(
                cleanSearch,
                cleanDiff,
                isFeatured,
                cleanIngredient,
                PageRequest.of(safePage - 1, safePerPage, Sort.by(Sort.Direction.DESC, "createdAt"))
        );

        List<RecipeDTO> items = pageData.getContent()
                .stream()
                .map(r -> recipeMapper.toDto(r, false, false))
                .toList();

        return PaginatedResponse.of(items, pageData.getTotalElements(), safePage, safePerPage,
                "Recipes retrieved successfully");
    }

    @Override
    @Transactional(readOnly = true)
    public RecipeDTO getRecipeById(String recipeId, boolean includeIngredients, boolean includeSteps) {
        Recipe recipe = recipeRepository.findById(recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe not found"));
        return recipeMapper.toDto(recipe, includeIngredients, includeSteps);
    }

    @Override
    public List<RecipeDTO> getRandomRecipes(int limit) {
        int safeLimit = (limit < 1 || limit > 100) ? 4 : limit;
        return recipeRepository.findRandomRecipes(safeLimit)
                .stream()
                .map(r -> recipeMapper.toDto(r, false, false))
                .toList();
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public RecipeDTO createRecipe(CreateRecipeRequest request) {
        Recipe recipe = new Recipe();
        recipe.setName(request.getName().trim());
        recipe.setDescription(request.getDescription().trim());
        recipe.setImageUrl(request.getImageUrl().trim());
        recipe.setCookTimeMinutes(request.getCookTimeMinutes());
        recipe.setDifficulty(request.getDifficulty().trim());
        recipe.setServings(request.getServings() != null ? request.getServings() : 2);
        recipe.setCuisineType(request.getCuisineType());
        recipe.setDietTags(request.getDietTags() != null ? request.getDietTags() : Collections.emptyList());
        recipe.setSource(request.getSource());
        recipe.setIsFeatured(Boolean.TRUE.equals(request.getIsFeatured()));

        Recipe saved = recipeRepository.save(recipe);
        if (request.getIngredients() != null) {
            upsertRecipeIngredients(saved, request.getIngredients(), false);
        }
        if (request.getSteps() != null) {
            upsertRecipeSteps(saved, request.getSteps(), false);
        }

        Recipe reloaded = recipeRepository.findById(saved.getId()).orElse(saved);
        return recipeMapper.toDto(reloaded, true, true);
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public RecipeDTO updateRecipe(String recipeId, UpdateRecipeRequest request) {
        Recipe recipe = recipeRepository.findById(recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe '" + recipeId + "' not found"));

        if (request.getName() != null) recipe.setName(request.getName().trim());
        if (request.getDescription() != null) recipe.setDescription(request.getDescription().trim());
        if (request.getImageUrl() != null) recipe.setImageUrl(request.getImageUrl().trim());
        if (request.getCookTimeMinutes() != null) recipe.setCookTimeMinutes(request.getCookTimeMinutes());
        if (request.getDifficulty() != null) recipe.setDifficulty(request.getDifficulty().trim());
        if (request.getServings() != null) recipe.setServings(request.getServings());
        if (request.getCuisineType() != null) recipe.setCuisineType(request.getCuisineType());
        if (request.getDietTags() != null) recipe.setDietTags(request.getDietTags());
        if (request.getSource() != null) recipe.setSource(request.getSource());
        if (request.getIsFeatured() != null) recipe.setIsFeatured(request.getIsFeatured());
        if (request.getTotalFavorites() != null) recipe.setTotalFavorites(request.getTotalFavorites());
        if (request.getTotalViews() != null) recipe.setTotalViews(request.getTotalViews());

        recipeRepository.save(recipe);
        if (request.getIngredients() != null) {
            upsertRecipeIngredients(recipe, request.getIngredients(), true);
        }
        if (request.getSteps() != null) {
            upsertRecipeSteps(recipe, request.getSteps(), true);
        }

        Recipe reloaded = recipeRepository.findById(recipeId).orElse(recipe);
        return recipeMapper.toDto(reloaded, true, true);
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public Map<String, String> deleteRecipe(String recipeId) {
        Recipe recipe = recipeRepository.findById(recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe '" + recipeId + "' not found"));
        recipeRepository.delete(recipe);
        return Map.of("message", "Recipe '" + recipe.getName() + "' deleted successfully");
    }

    @Override
    @Transactional(readOnly = true)
    public List<RecipeIngredientDTO> getRecipeIngredients(String recipeId) {
        if (!recipeRepository.existsById(recipeId)) {
            throw new AppException(ErrorCode.NOT_FOUND, "Recipe '" + recipeId + "' not found");
        }
        return recipeIngredientRepository.findByRecipeIdOrderBySortOrderAsc(recipeId)
                .stream()
                .map(ri -> recipeMapper.toRecipeIngredientDto(ri, true))
                .toList();
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public RecipeIngredientDTO addRecipeIngredient(String recipeId, RecipeIngredientItemRequest request) {
        Recipe recipe = recipeRepository.findById(recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe '" + recipeId + "' not found"));
        if (request.getIngredientId() == null || request.getIngredientId().isBlank()) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Missing required field: ingredient_id");
        }
        if (request.getQuantity() == null && request.getAmount() == null) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Missing required field: quantity");
        }

        Ingredient ingredient = ingredientRepository.findById(request.getIngredientId())
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND,
                        "Ingredient '" + request.getIngredientId() + "' not found"));

        String[] qu = resolveQuantityUnit(request);
        RecipeIngredient row = new RecipeIngredient();
        row.setRecipe(recipe);
        row.setIngredient(ingredient);
        row.setQuantity(qu[0]);
        row.setUnit(qu[1]);
        row.setIsOptional(Boolean.TRUE.equals(request.getIsOptional()));
        row.setSortOrder(request.getSortOrder() != null ? request.getSortOrder() : 0);

        return recipeMapper.toRecipeIngredientDto(recipeIngredientRepository.save(row), true);
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public RecipeIngredientDTO updateRecipeIngredient(
            String recipeId, String recipeIngredientId, RecipeIngredientItemRequest request) {
        RecipeIngredient row = recipeIngredientRepository.findByIdAndRecipeId(recipeIngredientId, recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND,
                        "Recipe ingredient '" + recipeIngredientId + "' not found"));

        if (request.getIngredientId() != null && !request.getIngredientId().isBlank()) {
            Ingredient ing = ingredientRepository.findById(request.getIngredientId())
                    .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND,
                            "Ingredient '" + request.getIngredientId() + "' not found"));
            row.setIngredient(ing);
        }
        if (request.getAmount() != null && request.getQuantity() == null) {
            String[] qu = IngredientAmountFormatter.parseLegacyAmount(request.getAmount());
            row.setQuantity(qu[0]);
            row.setUnit(qu[1]);
        } else {
            if (request.getQuantity() != null) row.setQuantity(request.getQuantity().trim());
            if (request.getUnit() != null) row.setUnit(request.getUnit().trim());
        }
        if (request.getIsOptional() != null) row.setIsOptional(request.getIsOptional());
        if (request.getSortOrder() != null) row.setSortOrder(request.getSortOrder());

        return recipeMapper.toRecipeIngredientDto(recipeIngredientRepository.save(row), true);
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public Map<String, String> deleteRecipeIngredient(String recipeId, String recipeIngredientId) {
        RecipeIngredient row = recipeIngredientRepository.findByIdAndRecipeId(recipeIngredientId, recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND,
                        "Recipe ingredient '" + recipeIngredientId + "' not found"));
        recipeIngredientRepository.delete(row);
        return Map.of("message", "Recipe ingredient deleted successfully");
    }

    @Override
    @Transactional(readOnly = true)
    public List<RecipeStepDTO> getRecipeSteps(String recipeId) {
        if (!recipeRepository.existsById(recipeId)) {
            throw new AppException(ErrorCode.NOT_FOUND, "Recipe '" + recipeId + "' not found");
        }
        return recipeStepRepository.findByRecipeIdOrderByStepNumberAsc(recipeId)
                .stream()
                .map(recipeMapper::toRecipeStepDto)
                .toList();
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public RecipeStepDTO addRecipeStep(String recipeId, RecipeStepItemRequest request) {
        Recipe recipe = recipeRepository.findById(recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe '" + recipeId + "' not found"));
        if (request.getDescription() == null || request.getDescription().isBlank()) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Missing required field: description");
        }

        int stepNumber = request.getStepNumber() != null
                ? request.getStepNumber()
                : (int) recipeStepRepository.countByRecipeId(recipeId) + 1;

        RecipeStep step = new RecipeStep();
        step.setRecipe(recipe);
        step.setStepNumber(stepNumber);
        step.setTitle(request.getTitle());
        step.setDescription(request.getDescription());
        step.setImageUrl(request.getImageUrl());
        step.setDurationMinutes(request.getDurationMinutes());
        step.setTip(request.getTip());

        return recipeMapper.toRecipeStepDto(recipeStepRepository.save(step));
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public RecipeStepDTO updateRecipeStep(String recipeId, String stepId, RecipeStepItemRequest request) {
        RecipeStep step = recipeStepRepository.findByIdAndRecipeId(stepId, recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe step '" + stepId + "' not found"));

        if (request.getStepNumber() != null) step.setStepNumber(request.getStepNumber());
        if (request.getTitle() != null) step.setTitle(request.getTitle());
        if (request.getDescription() != null) step.setDescription(request.getDescription());
        if (request.getImageUrl() != null) step.setImageUrl(request.getImageUrl());
        if (request.getDurationMinutes() != null) step.setDurationMinutes(request.getDurationMinutes());
        if (request.getTip() != null) step.setTip(request.getTip());

        return recipeMapper.toRecipeStepDto(recipeStepRepository.save(step));
    }

    @Override
    @Transactional
    @CacheEvict(value = CacheConfig.CACHE_RECIPES_RAG, allEntries = true)
    public Map<String, String> deleteRecipeStep(String recipeId, String stepId) {
        RecipeStep step = recipeStepRepository.findByIdAndRecipeId(stepId, recipeId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND, "Recipe step '" + stepId + "' not found"));
        recipeStepRepository.delete(step);
        return Map.of("message", "Recipe step deleted successfully");
    }

    @Override
    @Transactional(readOnly = true)
    @Cacheable(value = CacheConfig.CACHE_RECIPES_RAG)
    public List<Map<String, Object>> getRecipesForRagContext() {
        List<Recipe> recipes = recipeRepository.findAll();
        List<Map<String, Object>> result = new java.util.ArrayList<>();
        for (Recipe r : recipes) {
            List<Map<String, Object>> ingredients = new java.util.ArrayList<>();
            for (RecipeIngredient ri : r.getRecipeIngredients()) {
                if (ri.getIngredient() != null) {
                    Map<String, Object> ing = new java.util.LinkedHashMap<>();
                    ing.put("name", ri.getIngredient().getName());
                    ing.put("quantity", ri.getQuantity() != null ? ri.getQuantity() : "");
                    ing.put("unit", ri.getUnit() != null ? ri.getUnit() : "");
                    ingredients.add(ing);
                }
            }

            StringBuilder stepsSb = new StringBuilder();
            for (RecipeStep step : r.getSteps()) {
                String stepTitle = (step.getTitle() != null && !step.getTitle().isBlank())
                        ? "**" + step.getTitle() + "**" : "";
                stepsSb.append("Bước ").append(step.getStepNumber()).append(": ")
                        .append(stepTitle).append(" ").append(step.getDescription());
                if (step.getTip() != null && !step.getTip().isBlank()) {
                    stepsSb.append(" (Mẹo: ").append(step.getTip()).append(")");
                }
                stepsSb.append("\n");
            }

            Map<String, Object> map = new java.util.LinkedHashMap<>();
            map.put("id", r.getId());
            map.put("name", r.getName());
            map.put("description", r.getDescription() != null ? r.getDescription() : "");
            map.put("steps", stepsSb.toString().trim());
            map.put("ingredients", ingredients);
            map.put("image_url", MediaUrlResolver.resolveImageUrl(
                    r.getImageUrl(), r.getName(),
                    mediaProperties.getPublicUrl(), mediaProperties.getStaticRootPath()));
            map.put("cook_time_minutes", r.getCookTimeMinutes());
            map.put("difficulty", r.getDifficulty());
            map.put("servings", r.getServings());
            result.add(map);
        }
        return result;
    }

    private void upsertRecipeIngredients(Recipe recipe, List<RecipeIngredientItemRequest> items, boolean clearExisting) {
        if (clearExisting) {
            recipe.getRecipeIngredients().clear();
            recipeIngredientRepository.deleteByRecipeId(recipe.getId());
        }
        for (int i = 0; i < items.size(); i++) {
            RecipeIngredientItemRequest item = items.get(i);
            Ingredient ing = null;
            if (item.getIngredientId() != null && !item.getIngredientId().isBlank()) {
                ing = ingredientRepository.findById(item.getIngredientId())
                        .orElseThrow(() -> new AppException(ErrorCode.BAD_REQUEST,
                                "Ingredient '" + item.getIngredientId() + "' not found"));
            }
            String[] qu = resolveQuantityUnit(item);
            RecipeIngredient row = new RecipeIngredient();
            row.setRecipe(recipe);
            row.setIngredient(ing);
            row.setQuantity(qu[0]);
            row.setUnit(qu[1]);
            row.setIsOptional(Boolean.TRUE.equals(item.getIsOptional()));
            row.setSortOrder(item.getSortOrder() != null ? item.getSortOrder() : i);
            recipe.getRecipeIngredients().add(recipeIngredientRepository.save(row));
        }
    }

    private void upsertRecipeSteps(Recipe recipe, List<RecipeStepItemRequest> items, boolean clearExisting) {
        if (clearExisting) {
            recipe.getSteps().clear();
            recipeStepRepository.deleteByRecipeId(recipe.getId());
        }
        for (int i = 0; i < items.size(); i++) {
            RecipeStepItemRequest item = items.get(i);
            if (item.getDescription() == null || item.getDescription().isBlank()) {
                throw new AppException(ErrorCode.BAD_REQUEST, "Each step needs description");
            }
            RecipeStep step = new RecipeStep();
            step.setRecipe(recipe);
            step.setStepNumber(item.getStepNumber() != null ? item.getStepNumber() : i + 1);
            step.setTitle(item.getTitle());
            step.setDescription(item.getDescription());
            step.setImageUrl(item.getImageUrl());
            step.setDurationMinutes(item.getDurationMinutes());
            step.setTip(item.getTip());
            recipe.getSteps().add(recipeStepRepository.save(step));
        }
    }

    private String[] resolveQuantityUnit(RecipeIngredientItemRequest item) {
        String quantity = item.getQuantity() == null ? "" : item.getQuantity().trim();
        String unit = item.getUnit() == null ? "" : item.getUnit().trim();
        if (quantity.isEmpty() && item.getAmount() != null && !item.getAmount().isBlank()) {
            return IngredientAmountFormatter.parseLegacyAmount(item.getAmount());
        }
        return new String[]{quantity, unit};
    }
}
