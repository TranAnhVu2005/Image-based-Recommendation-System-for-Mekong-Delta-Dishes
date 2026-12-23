package com.ctu.nckh.foodrecommendation.module.chat.request;

import lombok.Data;

import java.util.List;

/**
 * Payload gửi tin nhắn tới trợ lý nấu ăn Opop (Backend sẽ tự gắn ngữ cảnh Tủ bếp của người dùng).
 */
@Data
public class SendChatMessageRequest {
    private String content;
    private List<String> userPantry;
}
