package com.ctu.nckh.foodrecommendation.module.favorite;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.module.favorite.service.FavoriteService;
import com.ctu.nckh.foodrecommendation.security.UserIdResolver;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * Controller REST quản lý danh sách Món yêu thích lưu trong MySQL theo tài khoản người dùng.
 */
@RestController
@RequestMapping("/api/favorites")
@RequiredArgsConstructor
@Tag(name = "Favorites", description = "Database-backed favorite recipes endpoints")
public class FavoriteController {

    private final FavoriteService favoriteService;
    private final UserIdResolver userIdResolver;

    @GetMapping
    public ResponseEntity<ApiResponse<Map<String, Object>>> listFavorites(HttpServletRequest httpRequest) {
        String userId = userIdResolver.resolve(httpRequest);
        return ResponseEntity.ok(ApiResponse.ok(
                favoriteService.getFavorites(userId),
                "Lấy danh sách món yêu thích thành công"
        ));
    }

    @PostMapping("/{recipeId}/toggle")
    public ResponseEntity<ApiResponse<Map<String, Object>>> toggleFavorite(
            @PathVariable String recipeId,
            HttpServletRequest httpRequest) {
        String userId = userIdResolver.resolve(httpRequest);
        return ResponseEntity.ok(ApiResponse.ok(
                favoriteService.toggleFavorite(userId, recipeId),
                "Cập nhật món yêu thích thành công"
        ));
    }

    @DeleteMapping("/{recipeId}")
    public ResponseEntity<ApiResponse<Map<String, Object>>> removeFavorite(
            @PathVariable String recipeId,
            HttpServletRequest httpRequest) {
        String userId = userIdResolver.resolve(httpRequest);
        return ResponseEntity.ok(ApiResponse.ok(
                favoriteService.removeFavorite(userId, recipeId),
                "Đã xóa khỏi món yêu thích"
        ));
    }
}
