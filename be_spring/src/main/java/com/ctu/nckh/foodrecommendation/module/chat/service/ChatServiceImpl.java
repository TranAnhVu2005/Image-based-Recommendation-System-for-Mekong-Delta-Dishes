package com.ctu.nckh.foodrecommendation.module.chat.service;

import com.ctu.nckh.foodrecommendation.common.client.AiServiceClient;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.module.recipe.service.RecipeService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Nghiệp vụ Chat Trợ lý AI RAG (Phase 1 Parity: lưu phiên in-memory bằng ConcurrentHashMap giống Flask).
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ChatServiceImpl implements ChatService {

    private static final String DEFAULT_TITLE = "Cuộc trò chuyện mới";

    private final RecipeService recipeService;
    private final AiServiceClient aiServiceClient;

    private final Map<String, SessionState> sessions = new ConcurrentHashMap<>();

    @Override
    public Map<String, Object> createSession(String title) {
        String id = UUID.randomUUID().toString();
        String now = Instant.now().toString();
        String resolvedTitle = (title != null && !title.isBlank()) ? title.trim() : DEFAULT_TITLE;
        SessionState state = new SessionState(id, resolvedTitle, now, now, new CopyOnWriteArrayList<>());
        sessions.put(id, state);
        return serializeSession(state);
    }

    @Override
    public List<Map<String, Object>> listSessions() {
        return sessions.values().stream()
                .sorted(Comparator.comparing((SessionState s) -> s.updatedAt).reversed())
                .map(this::serializeSession)
                .toList();
    }

    @Override
    public List<Map<String, Object>> getMessages(String sessionId) {
        SessionState state = sessions.get(sessionId);
        if (state == null) {
            throw new AppException(ErrorCode.NOT_FOUND, "Chat session '" + sessionId + "' not found");
        }
        return new ArrayList<>(state.messages);
    }

    @Override
    public Map<String, Object> sendMessage(String sessionId, String content, List<String> userPantry) {
        SessionState state = sessions.get(sessionId);
        if (state == null) {
            throw new AppException(ErrorCode.NOT_FOUND, "Chat session '" + sessionId + "' not found");
        }
        if (content == null || content.isBlank()) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Message content is required");
        }

        String trimmed = content.trim();
        String now = Instant.now().toString();

        Map<String, Object> userMsg = new LinkedHashMap<>();
        userMsg.put("id", UUID.randomUUID().toString());
        userMsg.put("role", "user");
        userMsg.put("content", trimmed);
        userMsg.put("created_at", now);
        state.messages.add(userMsg);

        List<Map<String, Object>> recipesContext = recipeService.getRecipesForRagContext();
        String assistantContent;
        List<Map<String, Object>> suggestedRecipes = Collections.emptyList();

        try {
            AiServiceClient.ChatAiReply reply = aiServiceClient.sendChatMessage(
                    sessionId, state.title, trimmed, recipesContext, userPantry);
            assistantContent = reply.content();
            suggestedRecipes = reply.suggestedRecipes();
        } catch (Exception ex) {
            log.warn("AI chat call failed: {}", ex.getMessage());
            assistantContent = "Xin lỗi, tôi đang gặp sự cố kết nối với AI service. "
                    + "Vui lòng thử lại sau hoặc kiểm tra xem AI service đã chạy chưa.";
        }

        String replyTime = Instant.now().toString();
        Map<String, Object> assistantMsg = new LinkedHashMap<>();
        assistantMsg.put("id", UUID.randomUUID().toString());
        assistantMsg.put("role", "assistant");
        assistantMsg.put("content", assistantContent);
        assistantMsg.put("suggested_recipes", suggestedRecipes);
        assistantMsg.put("created_at", replyTime);
        state.messages.add(assistantMsg);

        state.updatedAt = replyTime;
        autoUpdateTitle(state, trimmed);

        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("session", serializeSession(state));
        payload.put("user_message", userMsg);
        payload.put("assistant_message", assistantMsg);
        return payload;
    }

    @Override
    public Map<String, String> deleteSession(String sessionId) {
        SessionState removed = sessions.remove(sessionId);
        if (removed == null) {
            throw new AppException(ErrorCode.NOT_FOUND, "Chat session '" + sessionId + "' not found");
        }
        return Map.of("message", "Chat session deleted successfully");
    }

    private Map<String, Object> serializeSession(SessionState state) {
        Map<String, Object> map = new LinkedHashMap<>();
        map.put("id", state.id);
        map.put("title", state.title);
        map.put("created_at", state.createdAt);
        map.put("updated_at", state.updatedAt);
        map.put("message_count", state.messages.size());
        return map;
    }

    private void autoUpdateTitle(SessionState state, String firstUserContent) {
        if (!DEFAULT_TITLE.equals(state.title)) {
            return;
        }
        String truncated = firstUserContent.length() > 40
                ? firstUserContent.substring(0, 40) + "..."
                : firstUserContent;
        state.title = truncated;
    }

    private static class SessionState {
        final String id;
        volatile String title;
        final String createdAt;
        volatile String updatedAt;
        final List<Map<String, Object>> messages;

        SessionState(String id, String title, String createdAt, String updatedAt, List<Map<String, Object>> messages) {
            this.id = id;
            this.title = title;
            this.createdAt = createdAt;
            this.updatedAt = updatedAt;
            this.messages = messages;
        }
    }
}
