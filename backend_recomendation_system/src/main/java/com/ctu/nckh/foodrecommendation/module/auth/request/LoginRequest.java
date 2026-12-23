package com.ctu.nckh.foodrecommendation.module.auth.request;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Payload đăng nhập: nhận `identifier` (email hoặc số điện thoại), `password` và tùy chọn `remember_me`.
 */
@Data
public class LoginRequest {

    @NotBlank(message = "Vui lòng nhập email hoặc số điện thoại")
    private String identifier;

    @NotBlank(message = "Vui lòng nhập mật khẩu")
    private String password;

    private Boolean rememberMe = true;
}
