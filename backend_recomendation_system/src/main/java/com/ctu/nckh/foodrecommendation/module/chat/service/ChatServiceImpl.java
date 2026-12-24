package com.ctu.nckh.foodrecommendation.module.chat.service;

import com.ctu.nckh.foodrecommendation.common.client.AiServiceClient;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.entity.FavoriteRecipe;
import com.ctu.nckh.foodrecommendation.entity.Recipe;
import com.ctu.nckh.foodrecommendation.entity.ScanSession;
import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.ctu.nckh.foodrecommendation.module.pantry.dto.PantryItemDTO;
import com.ctu.nckh.foodrecommendation.module.pantry.service.PantryService;
import com.ctu.nckh.foodrecommendation.module.recipe.service.RecipeService;
import com.ctu.nckh.foodrecommendation.repository.FavoriteRecipeRepository;
import com.ctu.nckh.foodrecommendation.repository.ScanSessionRepository;
import com.ctu.nckh.foodrecommendation.repository.UserAccountRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Nghiệp vụ Chat Trợ lý Opop (Context-Aware RAG) — tự động gom hồ sơ người dùng hiện tại
 * (tên, tủ bếp kèm định lượng, món yêu thích, phiên quét gần nhất, danh sách đi chợ) gửi sang food-ai-service.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ChatServiceImpl implements ChatService {

    private static final String DEFAULT_TITLE = "Cuộc trò chuyện mới";

    private final RecipeService recipeService;
    private final PantryService pantryService;
    private final AiServiceClient aiServiceClient;
    private final UserAccountRepository userAccountRepository;
    private final FavoriteRecipeRepository favoriteRecipeRepository;
    private final ScanSessionRepository scanSessionRepository;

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
        return sendMessage(sessionId, content, userPantry, null, null);
    }

    @Override
    public Map<String, Object> sendMessage(String sessionId, String content, List<String> userPantry, String userId) {
        return sendMessage(sessionId, content, userPantry, userId, null);
    }

    @Override
    public Map<String, Object> sendMessage(
            String sessionId,
            String content,
            List<String> userPantry,
            String userId,
            List<Map<String, Object>> shoppingList
    ) {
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

        List<PantryItemDTO> pantryDtos = loadUserPantryDtos(userId);
        List<String> resolvedPantry = resolveUserPantry(userPantry, pantryDtos);
        Map<String, Object> userContext = buildUserContext(userId, pantryDtos, resolvedPantry, shoppingList);
        List<Map<String, Object>> recipesContext = recipeService.getRecipesForRagContext();

        String assistantContent;
        List<Map<String, Object>> suggestedRecipes = Collections.emptyList();

        try {
            AiServiceClient.ChatAiReply reply = aiServiceClient.sendChatMessage(
                    sessionId, state.title, trimmed, recipesContext, resolvedPantry, userContext);
            assistantContent = reply.content();
            suggestedRecipes = reply.suggestedRecipes();
        } catch (Exception ex) {
            log.warn("AI chat call failed: {}", ex.getMessage());
            assistantContent = "Xin lỗi, tôi đang gặp sự cố kết nối với AI service. "
                    + "Vui lòng thử lại sau hoặc kiểm tra trạng thái AI service trong mục Hệ thống & Tiện ích.";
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

    private List<PantryItemDTO> loadUserPantryDtos(String userId) {
        if (userId == null || userId.isBlank()) {
            return Collections.emptyList();
        }
        try {
            List<PantryItemDTO> items = pantryService.getPantry(userId);
            return items != null ? items : Collections.emptyList();
        } catch (Exception ex) {
            log.debug("Could not resolve pantry context for user '{}': {}", userId, ex.getMessage());
            return Collections.emptyList();
        }
    }

    private List<String> resolveUserPantry(List<String> explicitPantry, List<PantryItemDTO> pantryDtos) {
        if (explicitPantry != null && !explicitPantry.isEmpty()) {
            return explicitPantry.stream()
                    .filter(Objects::nonNull)
                    .map(String::trim)
                    .filter(s -> !s.isEmpty())
                    .distinct()
                    .toList();
        }
        if (pantryDtos.isEmpty()) {
            return Collections.emptyList();
        }
        return pantryDtos.stream()
                .map(PantryItemDTO::getIngredient)
                .filter(Objects::nonNull)
                .map(ing -> ing.getName() == null ? "" : ing.getName().trim())
                .filter(s -> !s.isEmpty())
                .distinct()
                .toList();
    }

    private Map<String, Object> buildUserContext(
            String userId,
            List<PantryItemDTO> pantryDtos,
            List<String> resolvedPantry,
            List<Map<String, Object>> shoppingList
    ) {
        Map<String, Object> ctx = new LinkedHashMap<>();

        // 1. Tên người dùng (nếu đã đăng nhập)
        if (userId != null && !userId.isBlank()) {
            try {
                Optional<UserAccount> userOpt = userAccountRepository.findById(userId);
                if (userOpt.isPresent() && userOpt.get().getFullName() != null
                        && !userOpt.get().getFullName().isBlank()) {
                    ctx.put("user_name", userOpt.get().getFullName().trim());
                }
            } catch (Exception ex) {
                log.debug("Could not load user name for '{}': {}", userId, ex.getMessage());
            }
        }

        // 2. Nguyên liệu trong Tủ bếp (kèm định lượng)
        List<Map<String, Object>> pantryCtx = new ArrayList<>();
        if (!pantryDtos.isEmpty()) {
            for (PantryItemDTO item : pantryDtos) {
                if (item.getIngredient() == null || item.getIngredient().getName() == null) continue;
                String name = item.getIngredient().getName().trim();
                if (name.isEmpty()) continue;
                Map<String, Object> entry = new LinkedHashMap<>();
                entry.put("name", name);
                entry.put("quantity", item.getQuantity() != null ? item.getQuantity().trim() : "");
                pantryCtx.add(entry);
            }
        } else if (!resolvedPantry.isEmpty()) {
            for (String name : resolvedPantry) {
                Map<String, Object> entry = new LinkedHashMap<>();
                entry.put("name", name);
                entry.put("quantity", "");
                pantryCtx.add(entry);
            }
        }
        ctx.put("pantry_items", pantryCtx);

        // 3. Món yêu thích (tối đa 20 món gần nhất)
        List<Map<String, Object>> favoriteCtx = new ArrayList<>();
        if (userId != null && !userId.isBlank()) {
            try {
                List<FavoriteRecipe> favorites = favoriteRecipeRepository.findAllByUserIdWithRecipe(userId);
                int limit = Math.min(favorites.size(), 20);
                for (int i = 0; i < limit; i++) {
                    Recipe r = favorites.get(i).getRecipe();
                    if (r == null) continue;
                    Map<String, Object> entry = new LinkedHashMap<>();
                    entry.put("id", r.getId());
                    entry.put("name", r.getName());
                    entry.put("cook_time_minutes", r.getCookTimeMinutes());
                    entry.put("difficulty", r.getDifficulty());
                    entry.put("image_url", r.getImageUrl());
                    favoriteCtx.add(entry);
                }
            } catch (Exception ex) {
                log.debug("Could not load favorites for '{}': {}", userId, ex.getMessage());
            }
        }
        ctx.put("favorite_recipes", favoriteCtx);

        // 4. Lần quét ảnh gần nhất
        if (userId != null && !userId.isBlank()) {
            try {
                Optional<ScanSession> latestOpt = scanSessionRepository.findFirstByUserIdOrderByCreatedAtDesc(userId);
                if (latestOpt.isPresent()) {
                    ScanSession latest = latestOpt.get();
                    List<String> scannedNames = new ArrayList<>();
                    if (latest.getMatchedIngredients() != null) {
                        for (Map<String, Object> m : latest.getMatchedIngredients()) {
                            Object n = m.getOrDefault("name", m.get("detected_name"));
                            if (n != null && !String.valueOf(n).isBlank()) {
                                scannedNames.add(String.valueOf(n).trim());
                            }
                        }
                    }
                    Map<String, Object> recentScan = new LinkedHashMap<>();
                    recentScan.put("ingredients", scannedNames.stream().distinct().toList());
                    recentScan.put("created_at", latest.getCreatedAt() != null ? latest.getCreatedAt().toString() : "");
                    ctx.put("recent_scan", recentScan);
                }
            } catch (Exception ex) {
                log.debug("Could not load recent scan for '{}': {}", userId, ex.getMessage());
            }
        }

        // 5. Danh sách đi chợ do Frontend gửi kèm
        ctx.put("shopping_list", shoppingList != null ? shoppingList : Collections.emptyList());

        return ctx;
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
