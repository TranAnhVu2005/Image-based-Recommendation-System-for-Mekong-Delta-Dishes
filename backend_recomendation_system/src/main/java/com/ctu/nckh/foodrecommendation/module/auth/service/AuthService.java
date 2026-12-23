package com.ctu.nckh.foodrecommendation.module.auth.service;

import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthResponse;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthUserDTO;
import com.ctu.nckh.foodrecommendation.module.auth.request.LoginRequest;
import com.ctu.nckh.foodrecommendation.module.auth.request.RegisterRequest;

/**
 * Interface định nghĩa nghiệp vụ xác thực: đăng ký, đăng nhập, đăng xuất và chuyển đổi Entity sang DTO.
 */
public interface AuthService {

    AuthResponse register(RegisterRequest request);

    AuthResponse login(LoginRequest request);

    AuthUserDTO toDto(UserAccount user);

    void logout(UserAccount user);
}
