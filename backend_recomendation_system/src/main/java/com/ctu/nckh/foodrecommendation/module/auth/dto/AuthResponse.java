package com.ctu.nckh.foodrecommendation.module.auth.dto;

public record AuthResponse(
        String token,
        long expiresInSeconds,
        boolean rememberMe,
        AuthUserDTO user
) {}
