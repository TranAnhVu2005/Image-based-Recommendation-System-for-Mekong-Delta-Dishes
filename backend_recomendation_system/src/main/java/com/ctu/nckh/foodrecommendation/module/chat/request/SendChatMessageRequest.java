package com.ctu.nckh.foodrecommendation.module.chat.request;

import lombok.Data;

import java.util.List;
import java.util.Map;

/**
 * Payload gửi tin nhắn tới trợ lý nấu ăn Opop (Backend sẽ tự gắn ngữ cảnh Tủ bếp, Yêu thích, Lịch sử quét).
 */
@Data
public class SendChatMessageRequest {
    private String content;
    private List<String> userPantry;
    private List<Map<String, Object>> shoppingList;
}
