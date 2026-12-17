package com.ctu.nckh.foodrecommendation.security;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.stereotype.Component;

/**
 * Trích xuất định danh người dùng từ header X-User-Id -> query user_id -> 'anonymous'.
 */
@Component
public class UserIdResolver {

    public String resolve(HttpServletRequest request) {
        String header = request.getHeader("X-User-Id");
        if (header != null && !header.isBlank()) {
            return header.trim();
        }
        String query = request.getParameter("user_id");
        if (query != null && !query.isBlank()) {
            return query.trim();
        }
        return "anonymous";
    }
}
