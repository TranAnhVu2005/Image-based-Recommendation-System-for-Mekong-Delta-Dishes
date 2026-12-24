package com.ctu.nckh.foodrecommendation.module.chat.service;

import java.util.List;
import java.util.Map;

/**
 * Interface chuyển tiếp và quản lý hội thoại giữa ứng dụng Flutter và AI Service RAG Chat.
 */
public interface ChatService {
    Map<String, Object> createSession(String title);
    List<Map<String, Object>> listSessions();
    List<Map<String, Object>> getMessages(String sessionId);
    Map<String, Object> sendMessage(String sessionId, String content, List<String> userPantry);
    Map<String, Object> sendMessage(String sessionId, String content, List<String> userPantry, String userId);
    Map<String, Object> sendMessage(
            String sessionId,
            String content,
            List<String> userPantry,
            String userId,
            List<Map<String, Object>> shoppingList
    );
    Map<String, String> deleteSession(String sessionId);
}
