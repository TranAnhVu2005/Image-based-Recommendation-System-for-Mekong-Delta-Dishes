package com.ctu.nckh.foodrecommendation.module.auth.dto;

import java.time.LocalDateTime;

public record AuthUserDTO(
        String id,
        String username,
        String email,
        String fullName,
        LocalDateTime createdAt
) {}
