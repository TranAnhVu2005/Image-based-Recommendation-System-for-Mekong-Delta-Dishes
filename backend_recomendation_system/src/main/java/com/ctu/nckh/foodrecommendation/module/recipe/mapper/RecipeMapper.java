package com.ctu.nckh.foodrecommendation.module.recipe.mapper;

import com.ctu.nckh.foodrecommendation.common.util.MediaUrlResolver;
import com.ctu.nckh.foodrecommendation.config.MediaProperties;
import com.ctu.nckh.foodrecommendation.entity.Recipe;
import com.ctu.nckh.foodrecommendation.entity.RecipeIngredient;
import com.ctu.nckh.foodrecommendation.entity.RecipeStep;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.mapper.IngredientMapper;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeIngredientDTO;
import com.ctu.nckh.foodrecommendation.module.recipe.dto.RecipeStepDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.List;

/**
 * Chuyển đổi entity {@link Recipe}, {@link RecipeIngredient} và {@link RecipeStep} sang DTO,
 * đảm bảo URL ảnh món ăn được resolve đúng theo {@code API_PUBLIC_URL}.
 */
@Component
@RequiredArgsConstructor
public class RecipeMapper {

    private final IngredientMapper ingredientMapper;
    private final MediaProperties mediaProperties;

    public RecipeDTO toDto(Recipe entity, boolean includeIngredients, boolean includeSteps) {
        if (entity == null) return null;
        String resolvedUrl = MediaUrlResolver.resolveImageUrl(
                entity.getImageUrl(),
                entity.getName(),
                mediaProperties.getPublicUrl(),
                mediaProperties.getStaticRootPath()
        );

        List<RecipeIngredientDTO> ingredients = includeIngredients
                ? entity.getRecipeIngredients().stream()
                .map(ri -> toRecipeIngredientDto(ri, true))
                .toList()
                : null;

        List<RecipeStepDTO> steps = includeSteps
                ? entity.getSteps().stream()
                .map(this::toRecipeStepDto)
                .toList()
                : null;

        return new RecipeDTO(
                entity.getId(),
                entity.getName(),
                entity.getDescription(),
                resolvedUrl,
                entity.getCookTimeMinutes(),
                entity.getDifficulty(),
                entity.getServings(),
                entity.getCuisineType(),
                entity.getDietTags() != null ? entity.getDietTags() : Collections.emptyList(),
                entity.getSource(),
                Boolean.TRUE.equals(entity.getIsFeatured()),
                entity.getTotalFavorites() != null ? entity.getTotalFavorites() : 0,
                entity.getTotalViews() != null ? entity.getTotalViews() : 0,
                entity.getCreatedAt(),
                entity.getUpdatedAt(),
                ingredients,
                steps
        );
    }

    public RecipeIngredientDTO toRecipeIngredientDto(RecipeIngredient entity, boolean includeIngredient) {
        if (entity == null) return null;
        IngredientDTO ingDto = (includeIngredient && entity.getIngredient() != null)
                ? ingredientMapper.toIngredientDto(entity.getIngredient(), true)
                : null;
        String ingName = (includeIngredient && entity.getIngredient() != null)
                ? entity.getIngredient().getName()
                : null;

        return new RecipeIngredientDTO(
                entity.getId(),
                entity.getRecipe() != null ? entity.getRecipe().getId() : null,
                entity.getIngredient() != null ? entity.getIngredient().getId() : null,
                entity.getQuantity() != null ? entity.getQuantity() : "",
                entity.getUnit() != null ? entity.getUnit() : "",
                Boolean.TRUE.equals(entity.getIsOptional()),
                entity.getSortOrder() != null ? entity.getSortOrder() : 0,
                ingDto,
                ingName
        );
    }

    public RecipeStepDTO toRecipeStepDto(RecipeStep entity) {
        if (entity == null) return null;
        return new RecipeStepDTO(
                entity.getId(),
                entity.getRecipe() != null ? entity.getRecipe().getId() : null,
                entity.getStepNumber(),
                entity.getTitle(),
                entity.getDescription(),
                entity.getImageUrl(),
                entity.getDurationMinutes(),
                entity.getTip()
        );
    }
}
