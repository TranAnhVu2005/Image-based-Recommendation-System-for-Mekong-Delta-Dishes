package com.ctu.nckh.foodrecommendation.module.ingredient.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class IngredientDTO {
    private String id;
    private String name;
    private String icon;
    private String categoryId;
    private String imageUrl;
    private Boolean isPopular;
    private List<String> aliases;
    private LocalDateTime createdAt;

    @JsonInclude(JsonInclude.Include.NON_NULL)
    private CategoryDTO category;
}
