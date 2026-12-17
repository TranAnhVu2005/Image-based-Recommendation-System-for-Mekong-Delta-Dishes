package com.ctu.nckh.foodrecommendation.common.exception;

import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import lombok.Getter;

/**
 * Exception nghiệp vụ dùng chung trong toàn bộ các module.
 */
@Getter
public class AppException extends RuntimeException {
    private final ErrorCode errorCode;

    public AppException(ErrorCode errorCode, String message) {
        super(message);
        this.errorCode = errorCode;
    }
}
