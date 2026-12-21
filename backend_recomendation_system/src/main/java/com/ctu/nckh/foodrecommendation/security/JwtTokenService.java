package com.ctu.nckh.foodrecommendation.security;

import com.ctu.nckh.foodrecommendation.config.JwtProperties;
import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Optional;

/**
 * Ký và xác thực JWT chuẩn HS256 ({@code HmacSHA256}) không cần thư viện JWT ngoài.
 * Payload gồm {@code sub} (user_id), {@code username}, {@code full_name}, {@code auth_version}, {@code iat}, {@code exp}.
 */
@Component
@RequiredArgsConstructor
public class JwtTokenService {

    private static final String HEADER_JSON = "{\"alg\":\"HS256\",\"typ\":\"JWT\"}";
    private static final Base64.Encoder URL_ENCODER = Base64.getUrlEncoder().withoutPadding();
    private static final Base64.Decoder URL_DECODER = Base64.getUrlDecoder();

    private final JwtProperties jwtProperties;
    private final ObjectMapper objectMapper;

    public record JwtClaims(String userId, String username, String fullName, int authVersion, long expiresAt) {}

    public String issueToken(UserAccount user, boolean rememberMe) {
        long now = Instant.now().getEpochSecond();
        long ttl = rememberMe
                ? jwtProperties.getRememberExpirationSeconds()
                : jwtProperties.getExpirationSeconds();

        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("sub", user.getId());
        payload.put("username", user.getUsername());
        payload.put("full_name", user.getFullName());
        payload.put("auth_version", user.getAuthVersion());
        payload.put("iat", now);
        payload.put("exp", now + ttl);

        try {
            String headerPart = URL_ENCODER.encodeToString(HEADER_JSON.getBytes(StandardCharsets.UTF_8));
            String payloadPart = URL_ENCODER.encodeToString(objectMapper.writeValueAsBytes(payload));
            String signingInput = headerPart + "." + payloadPart;
            String signaturePart = URL_ENCODER.encodeToString(hmacSha256(signingInput));
            return signingInput + "." + signaturePart;
        } catch (Exception ex) {
            throw new IllegalStateException("Cannot sign JWT token", ex);
        }
    }

    public long getExpiresInSeconds(boolean rememberMe) {
        return rememberMe
                ? jwtProperties.getRememberExpirationSeconds()
                : jwtProperties.getExpirationSeconds();
    }

    public Optional<JwtClaims> parseAndVerify(String token) {
        if (token == null || token.isBlank()) return Optional.empty();
        String[] parts = token.trim().split("\\.");
        if (parts.length != 3) return Optional.empty();

        try {
            String signingInput = parts[0] + "." + parts[1];
            byte[] expectedSig = hmacSha256(signingInput);
            byte[] providedSig = URL_DECODER.decode(parts[2]);
            if (!MessageDigest.isEqual(expectedSig, providedSig)) {
                return Optional.empty();
            }

            byte[] payloadBytes = URL_DECODER.decode(parts[1]);
            Map<String, Object> claims = objectMapper.readValue(
                    payloadBytes,
                    new TypeReference<>() {}
            );

            long exp = ((Number) claims.getOrDefault("exp", 0)).longValue();
            long now = Instant.now().getEpochSecond();
            if (exp <= now) {
                return Optional.empty();
            }

            String sub = String.valueOf(claims.getOrDefault("sub", "")).trim();
            if (sub.isEmpty()) return Optional.empty();

            int authVersion = ((Number) claims.getOrDefault("auth_version", 1)).intValue();
            String username = String.valueOf(claims.getOrDefault("username", ""));
            String fullName = String.valueOf(claims.getOrDefault("full_name", ""));
            return Optional.of(new JwtClaims(sub, username, fullName, authVersion, exp));
        } catch (Exception ex) {
            return Optional.empty();
        }
    }

    private byte[] hmacSha256(String data) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        byte[] keyBytes = jwtProperties.getSecret().getBytes(StandardCharsets.UTF_8);
        mac.init(new SecretKeySpec(keyBytes, "HmacSHA256"));
        return mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
    }
}
