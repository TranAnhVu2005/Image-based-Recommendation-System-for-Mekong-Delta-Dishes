package com.ctu.nckh.foodrecommendation.module.auth.dto;

/**
 * DTO trả về sau khi đăng ký/đăng nhập thành công: chứa JWT token, thời hạn (`expires_in_seconds`), cờ `remember_me` và thông tin user.
 */
public record AuthResponse(
        String token,
        long expiresInSeconds,
        boolean rememberMe,
        AuthUserDTO user
) {}
