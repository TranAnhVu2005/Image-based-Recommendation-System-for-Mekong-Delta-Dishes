package com.ctu.nckh.foodrecommendation.module.pantry;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.module.pantry.dto.PantryItemDTO;
import com.ctu.nckh.foodrecommendation.module.pantry.request.AddPantryItemRequest;
import com.ctu.nckh.foodrecommendation.module.pantry.service.PantryService;
import com.ctu.nckh.foodrecommendation.security.UserIdResolver;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controller REST quản lý "Tủ bếp của tôi" theo từng người dùng (định danh qua header {@code X-User-Id}).
 */
@RestController
@RequestMapping("/api/pantry")
@RequiredArgsConstructor
@Tag(name = "Pantry", description = "User pantry endpoints")
public class PantryController {

    private final PantryService pantryService;
    private final UserIdResolver userIdResolver;

    @GetMapping
    public ResponseEntity<ApiResponse<List<PantryItemDTO>>> getPantry(HttpServletRequest httpRequest) {
        String userId = userIdResolver.resolve(httpRequest);
        return ResponseEntity.ok(ApiResponse.ok(
                pantryService.getPantry(userId),
                "Pantry retrieved successfully"
        ));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<PantryItemDTO>> addPantryItem(
            HttpServletRequest httpRequest,
            @Valid @RequestBody AddPantryItemRequest request) {
        String userId = userIdResolver.resolve(httpRequest);
        PantryItemDTO saved = pantryService.addItem(userId, request.getIngredientId(), request.getQuantity());
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(saved, "Pantry item saved successfully"));
    }

    @DeleteMapping("/{pantryItemId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deletePantryItem(
            HttpServletRequest httpRequest,
            @PathVariable String pantryItemId) {
        String userId = userIdResolver.resolve(httpRequest);
        return ResponseEntity.ok(ApiResponse.ok(
                pantryService.deleteItem(userId, pantryItemId),
                "Pantry item deleted successfully"
        ));
    }
}
