package com.ctu.nckh.foodrecommendation.security;

import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.ctu.nckh.foodrecommendation.repository.UserAccountRepository;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.Optional;

/**
 * Trích xuất định danh người dùng theo thứ tự ưu tiên:
 * 1. Header {@code Authorization: Bearer <jwt>} (xác thực chữ ký, hạn & {@code auth_version} trong DB).
 * 2. Fallback {@code X-User-Id} header -> query {@code user_id} -> {@code 'anonymous'}.
 */
@Component
@RequiredArgsConstructor
public class UserIdResolver {

    private final JwtTokenService jwtTokenService;
    private final UserAccountRepository userAccountRepository;

    public Optional<UserAccount> resolveAuthenticatedUser(HttpServletRequest request) {
        String authHeader = request.getHeader("Authorization");
        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            return Optional.empty();
        }
        String token = authHeader.substring("Bearer ".length()).trim();
        Optional<JwtTokenService.JwtClaims> claimsOpt = jwtTokenService.parseAndVerify(token);
        if (claimsOpt.isEmpty()) {
            return Optional.empty();
        }
        JwtTokenService.JwtClaims claims = claimsOpt.get();
        return userAccountRepository.findById(claims.userId())
                .filter(user -> user.getAuthVersion() != null && user.getAuthVersion() == claims.authVersion());
    }

    public String resolve(HttpServletRequest request) {
        Optional<UserAccount> authUser = resolveAuthenticatedUser(request);
        if (authUser.isPresent()) {
            return authUser.get().getId();
        }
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
