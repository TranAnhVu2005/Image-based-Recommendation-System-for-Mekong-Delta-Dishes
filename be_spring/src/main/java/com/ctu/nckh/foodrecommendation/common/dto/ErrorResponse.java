package com.ctu.nckh.foodrecommendation.common.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Khung phản hồi lỗi chuẩn khớp với error_response() bên Flask.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ErrorResponse {
    private boolean success;
    private String message;
    private Object errors;

    public static ErrorResponse of(String message, Object errors) {
        return new ErrorResponse(false, message, errors);
    }
}
