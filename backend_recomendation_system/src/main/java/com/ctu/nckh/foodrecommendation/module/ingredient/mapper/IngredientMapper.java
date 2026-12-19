package com.ctu.nckh.foodrecommendation.module.ingredient.mapper;

import com.ctu.nckh.foodrecommendation.common.util.MediaUrlResolver;
import com.ctu.nckh.foodrecommendation.config.MediaProperties;
import com.ctu.nckh.foodrecommendation.entity.Ingredient;
import com.ctu.nckh.foodrecommendation.entity.IngredientCategory;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.CategoryDTO;
import com.ctu.nckh.foodrecommendation.module.ingredient.dto.IngredientDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Collections;

/**
 * Chuyển đổi entity {@link IngredientCategory} và {@link Ingredient} sang DTO trả về cho API,
 * đồng thời chuẩn hóa đường dẫn ảnh qua {@link MediaUrlResolver}.
 */
@Component
@RequiredArgsConstructor
public class IngredientMapper {

    private final MediaProperties mediaProperties;

    public CategoryDTO toCategoryDto(IngredientCategory entity) {
        if (entity == null) return null;
        return new CategoryDTO(
                entity.getId(),
                entity.getSlug(),
                entity.getName(),
                entity.getIcon(),
                entity.getSortOrder()
        );
    }

    public IngredientDTO toIngredientDto(Ingredient entity, boolean includeCategory) {
        if (entity == null) return null;
        String resolvedUrl = MediaUrlResolver.resolveImageUrl(
                entity.getImageUrl(),
                entity.getName(),
                mediaProperties.getPublicUrl(),
                mediaProperties.getStaticRootPath()
        );
        return new IngredientDTO(
                entity.getId(),
                entity.getName(),
                entity.getIcon(),
                entity.getCategory() != null ? entity.getCategory().getId() : null,
                resolvedUrl,
                Boolean.TRUE.equals(entity.getIsPopular()),
                entity.getAliases() != null ? entity.getAliases() : Collections.emptyList(),
                entity.getCreatedAt(),
                includeCategory ? toCategoryDto(entity.getCategory()) : null
        );
    }
}
