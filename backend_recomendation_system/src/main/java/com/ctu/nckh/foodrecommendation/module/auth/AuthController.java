package com.ctu.nckh.foodrecommendation.module.auth;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthResponse;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthUserDTO;
import com.ctu.nckh.foodrecommendation.module.auth.request.LoginRequest;
import com.ctu.nckh.foodrecommendation.module.auth.request.RegisterRequest;
import com.ctu.nckh.foodrecommendation.module.auth.service.AuthService;
import com.ctu.nckh.foodrecommendation.security.UserIdResolver;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.Optional;

/**
 * Controller REST xác thực tài khoản người dùng (Đăng ký, Đăng nhập, Thông tin tài khoản, Đăng xuất) bằng JWT.
 */
@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
@Tag(name = "Auth", description = "JWT authentication endpoints")
public class AuthController {

    private final AuthService authService;
    private final UserIdResolver userIdResolver;

    @PostMapping("/register")
    public ResponseEntity<ApiResponse<AuthResponse>> register(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(authService.register(request), "Đăng ký tài khoản thành công"));
    }

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<AuthResponse>> login(@Valid @RequestBody LoginRequest request) {
        return ResponseEntity.ok(ApiResponse.ok(authService.login(request), "Đăng nhập thành công"));
    }

    @GetMapping("/me")
    public ResponseEntity<ApiResponse<AuthUserDTO>> me(HttpServletRequest httpRequest) {
        Optional<UserAccount> userOpt = userIdResolver.resolveAuthenticatedUser(httpRequest);
        if (userOpt.isEmpty()) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(new ApiResponse<>(false, "Phiên đăng nhập hết hạn hoặc không hợp lệ", null));
        }
        return ResponseEntity.ok(ApiResponse.ok(authService.toDto(userOpt.get()), "Lấy thông tin tài khoản thành công"));
    }

    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Map<String, Object>>> logout(HttpServletRequest httpRequest) {
        userIdResolver.resolveAuthenticatedUser(httpRequest).ifPresent(authService::logout);
        return ResponseEntity.ok(ApiResponse.ok(Map.of("logged_out", true), "Đăng xuất thành công"));
    }
}
