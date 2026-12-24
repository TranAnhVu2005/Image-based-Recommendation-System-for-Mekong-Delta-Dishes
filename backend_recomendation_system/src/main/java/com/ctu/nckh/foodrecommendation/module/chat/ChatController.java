package com.ctu.nckh.foodrecommendation.module.chat;

import com.ctu.nckh.foodrecommendation.common.dto.ApiResponse;
import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.module.chat.request.CreateChatSessionRequest;
import com.ctu.nckh.foodrecommendation.module.chat.request.SendChatMessageRequest;
import com.ctu.nckh.foodrecommendation.module.chat.service.ChatService;
import com.ctu.nckh.foodrecommendation.security.UserIdResolver;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controller REST quản lý phiên trò chuyện và gửi tin nhắn tới Trợ lý nấu ăn Opop (RAG).
 * Các endpoint dùng header {@code X-User-Id} để Backend tự động nạp nguyên liệu từ Tủ bếp khi client không gửi kèm.
 */
@RestController
@RequestMapping("/api/chat")
@RequiredArgsConstructor
@Tag(name = "Chat", description = "RAG-powered chat endpoints")
public class ChatController {

    private final ChatService chatService;
    private final UserIdResolver userIdResolver;

    @PostMapping("/sessions")
    public ResponseEntity<ApiResponse<Map<String, Object>>> createChatSession(
            @RequestBody(required = false) CreateChatSessionRequest request) {
        String title = request != null ? request.getTitle() : null;
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(chatService.createSession(title), "Chat session created successfully"));
    }

    @GetMapping("/sessions")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> listChatSessions() {
        return ResponseEntity.ok(ApiResponse.ok(
                chatService.listSessions(),
                "Chat sessions retrieved successfully"
        ));
    }

    @GetMapping("/sessions/{sessionId}/messages")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> getChatMessages(@PathVariable String sessionId) {
        return ResponseEntity.ok(ApiResponse.ok(
                chatService.getMessages(sessionId),
                "Chat messages retrieved successfully"
        ));
    }

    @PostMapping("/sessions/{sessionId}/messages")
    public ResponseEntity<ApiResponse<Map<String, Object>>> sendChatMessage(
            HttpServletRequest httpRequest,
            @PathVariable String sessionId,
            @RequestBody(required = false) SendChatMessageRequest request) {
        if (request == null || request.getContent() == null) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Missing required field: content");
        }
        String userId = userIdResolver.resolve(httpRequest);
        return ResponseEntity.ok(ApiResponse.ok(
                chatService.sendMessage(
                        sessionId,
                        request.getContent(),
                        request.getUserPantry(),
                        userId,
                        request.getShoppingList()
                ),
                "Message sent successfully"
        ));
    }

    @DeleteMapping("/sessions/{sessionId}")
    public ResponseEntity<ApiResponse<Map<String, String>>> deleteChatSession(@PathVariable String sessionId) {
        return ResponseEntity.ok(ApiResponse.ok(
                chatService.deleteSession(sessionId),
                "Chat session deleted successfully"
        ));
    }
}
