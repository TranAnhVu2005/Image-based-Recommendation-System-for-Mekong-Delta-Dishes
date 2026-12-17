package com.ctu.nckh.foodrecommendation.common.client;

import lombok.Getter;

/**
 * Ngoại lệ chuyên biệt khi giao tiếp HTTP với food-ai-service.
 */
@Getter
public class AiServiceException extends RuntimeException {
    private final int statusCode;

    public AiServiceException(String message, int statusCode) {
        super(message);
        this.statusCode = statusCode;
    }

    public AiServiceException(String message, int statusCode, Throwable cause) {
        super(message, cause);
        this.statusCode = statusCode;
    }
}
