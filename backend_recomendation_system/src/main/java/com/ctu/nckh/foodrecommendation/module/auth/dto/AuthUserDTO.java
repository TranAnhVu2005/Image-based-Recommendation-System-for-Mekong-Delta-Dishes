package com.ctu.nckh.foodrecommendation.module.auth.dto;

import java.time.LocalDateTime;

public record AuthUserDTO(
        String id,
        String email,
        String phoneNumber,
        String fullName,
        LocalDateTime createdAt
) {}
