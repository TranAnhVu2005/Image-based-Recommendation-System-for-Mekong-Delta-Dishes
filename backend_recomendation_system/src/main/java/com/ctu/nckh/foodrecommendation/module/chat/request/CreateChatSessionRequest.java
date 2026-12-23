package com.ctu.nckh.foodrecommendation.module.chat.request;

import lombok.Data;

/**
 * Payload tạo phiên trò chuyện mới với trợ lý nấu ăn Opop.
 */
@Data
public class CreateChatSessionRequest {
    private String title;
}
