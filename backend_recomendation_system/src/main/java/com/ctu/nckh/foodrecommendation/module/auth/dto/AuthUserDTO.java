package com.ctu.nckh.foodrecommendation.module.auth.dto;

import java.time.LocalDateTime;

/**
 * DTO thông tin tài khoản an toàn trả về cho client (không bao giờ lộ `password_hash`).
 */
public record AuthUserDTO(
        String id,
        String email,
        String phoneNumber,
        String fullName,
        LocalDateTime createdAt
) {}
