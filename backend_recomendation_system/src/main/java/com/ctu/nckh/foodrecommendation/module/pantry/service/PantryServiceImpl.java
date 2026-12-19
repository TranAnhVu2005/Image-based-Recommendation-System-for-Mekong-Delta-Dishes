package com.ctu.nckh.foodrecommendation.module.pantry.service;

import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.entity.Ingredient;
import com.ctu.nckh.foodrecommendation.entity.PantryItem;
import com.ctu.nckh.foodrecommendation.module.ingredient.mapper.IngredientMapper;
import com.ctu.nckh.foodrecommendation.module.pantry.dto.PantryItemDTO;
import com.ctu.nckh.foodrecommendation.repository.IngredientRepository;
import com.ctu.nckh.foodrecommendation.repository.PantryItemRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;

/**
 * Nghiệp vụ quản lý Tủ bếp của tôi theo {@code user_id}.
 * Khi thêm/cập nhật dùng truy vấn native {@code SELECT ... FOR UPDATE} để tránh race condition và tương thích cả MySQL 8+ lẫn MariaDB.
 */
@Service
@RequiredArgsConstructor
public class PantryServiceImpl implements PantryService {

    private final PantryItemRepository pantryItemRepository;
    private final IngredientRepository ingredientRepository;
    private final IngredientMapper ingredientMapper;

    @Override
    public List<PantryItemDTO> getPantry(String userId) {
        return pantryItemRepository.findByUserIdOrderByCreatedAtDesc(userId)
                .stream()
                .map(this::toDto)
                .toList();
    }

    @Override
    @Transactional
    public PantryItemDTO addItem(String userId, String ingredientId, String quantity) {
        Ingredient ingredient = ingredientRepository.findById(ingredientId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND,
                        "Ingredient '" + ingredientId + "' not found"));

        PantryItem item = pantryItemRepository.findForUpdateByUserIdAndIngredientId(userId, ingredientId)
                .orElse(null);

        if (item != null) {
            item.setQuantity(quantity.trim());
        } else {
            item = new PantryItem();
            item.setUserId(userId);
            item.setIngredient(ingredient);
            item.setQuantity(quantity.trim());
        }

        return toDto(pantryItemRepository.save(item));
    }

    @Override
    @Transactional
    public Map<String, String> deleteItem(String userId, String pantryItemId) {
        PantryItem item = pantryItemRepository.findByIdAndUserId(pantryItemId, userId)
                .orElseThrow(() -> new AppException(ErrorCode.NOT_FOUND,
                        "Pantry item '" + pantryItemId + "' not found"));
        pantryItemRepository.delete(item);
        return Map.of("message", "Pantry item deleted successfully");
    }

    private PantryItemDTO toDto(PantryItem item) {
        return new PantryItemDTO(
                item.getId(),
                item.getUserId(),
                item.getIngredient() != null ? item.getIngredient().getId() : null,
                item.getQuantity(),
                item.getIngredient() != null ? ingredientMapper.toIngredientDto(item.getIngredient(), true) : null,
                item.getCreatedAt(),
                item.getUpdatedAt()
        );
    }
}
