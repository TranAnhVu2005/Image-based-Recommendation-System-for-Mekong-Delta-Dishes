package com.ctu.nckh.foodrecommendation.module.auth.service;

import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthResponse;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthUserDTO;
import com.ctu.nckh.foodrecommendation.module.auth.request.LoginRequest;
import com.ctu.nckh.foodrecommendation.module.auth.request.RegisterRequest;

public interface AuthService {

    AuthResponse register(RegisterRequest request);

    AuthResponse login(LoginRequest request);

    AuthUserDTO toDto(UserAccount user);

    void logout(UserAccount user);
}
