package com.ctu.nckh.foodrecommendation.module.auth.service;

import com.ctu.nckh.foodrecommendation.common.enums.ErrorCode;
import com.ctu.nckh.foodrecommendation.common.exception.AppException;
import com.ctu.nckh.foodrecommendation.entity.UserAccount;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthResponse;
import com.ctu.nckh.foodrecommendation.module.auth.dto.AuthUserDTO;
import com.ctu.nckh.foodrecommendation.module.auth.request.LoginRequest;
import com.ctu.nckh.foodrecommendation.module.auth.request.RegisterRequest;
import com.ctu.nckh.foodrecommendation.repository.UserAccountRepository;
import com.ctu.nckh.foodrecommendation.security.JwtTokenService;
import com.ctu.nckh.foodrecommendation.security.PasswordHashService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Locale;
import java.util.UUID;

/**
 * Nghiệp vụ đăng ký, đăng nhập và đăng xuất (vô hiệu hóa token cũ bằng cách tăng {@code auth_version}).
 */
@Service
@RequiredArgsConstructor
public class AuthServiceImpl implements AuthService {

    private final UserAccountRepository userAccountRepository;
    private final PasswordHashService passwordHashService;
    private final JwtTokenService jwtTokenService;

    private static final String PHONE_PATTERN = "^0[0-9]{8,10}$";

    private String normalizePhone(String raw) {
        if (raw == null) return "";
        String cleaned = raw.trim().replaceAll("[\\s.-]", "");
        if (cleaned.startsWith("+84")) {
            cleaned = "0" + cleaned.substring(3);
        } else if (cleaned.startsWith("84") && cleaned.length() == 11) {
            cleaned = "0" + cleaned.substring(2);
        }
        return cleaned;
    }

    @Override
    @Transactional
    public AuthResponse register(RegisterRequest request) {
        String email = request.getEmail().trim().toLowerCase(Locale.ROOT);
        String phoneNumber = normalizePhone(request.getPhoneNumber());
        String fullName = request.getFullName().trim();
        boolean rememberMe = Boolean.TRUE.equals(request.getRememberMe());

        if (!phoneNumber.matches(PHONE_PATTERN)) {
            throw new AppException(ErrorCode.BAD_REQUEST, "Số điện thoại không hợp lệ (ví dụ: 0912345678)");
        }
        if (userAccountRepository.existsByEmailIgnoreCase(email)) {
            throw new AppException(ErrorCode.CONFLICT, "Email đã được đăng ký");
        }
        if (userAccountRepository.existsByPhoneNumber(phoneNumber)) {
            throw new AppException(ErrorCode.CONFLICT, "Số điện thoại đã được đăng ký");
        }

        UserAccount user = new UserAccount();
        user.setId(UUID.randomUUID().toString());
        user.setEmail(email);
        user.setPhoneNumber(phoneNumber);
        user.setFullName(fullName);
        user.setPasswordHash(passwordHashService.hash(request.getPassword()));
        user.setAuthVersion(1);
        user = userAccountRepository.save(user);

        String token = jwtTokenService.issueToken(user, rememberMe);
        long expiresIn = jwtTokenService.getExpiresInSeconds(rememberMe);
        return new AuthResponse(token, expiresIn, rememberMe, toDto(user));
    }

    @Override
    @Transactional(readOnly = true)
    public AuthResponse login(LoginRequest request) {
        String rawIdentifier = request.getIdentifier().trim();
        String lowerIdentifier = rawIdentifier.toLowerCase(Locale.ROOT);
        boolean rememberMe = Boolean.TRUE.equals(request.getRememberMe());

        UserAccount user;
        if (rawIdentifier.contains("@")) {
            user = userAccountRepository.findByEmailIgnoreCase(lowerIdentifier)
                    .orElseThrow(() -> new AppException(
                            ErrorCode.BAD_REQUEST,
                            "Email/số điện thoại hoặc mật khẩu không đúng"
                    ));
        } else {
            String normalizedPhone = normalizePhone(rawIdentifier);
            user = userAccountRepository.findByPhoneNumber(normalizedPhone)
                    .or(() -> userAccountRepository.findByEmailIgnoreCase(lowerIdentifier))
                    .orElseThrow(() -> new AppException(
                            ErrorCode.BAD_REQUEST,
                            "Email/số điện thoại hoặc mật khẩu không đúng"
                    ));
        }

        if (!passwordHashService.matches(request.getPassword(), user.getPasswordHash())) {
            throw new AppException(
                    ErrorCode.BAD_REQUEST,
                    "Email/số điện thoại hoặc mật khẩu không đúng"
            );
        }

        String token = jwtTokenService.issueToken(user, rememberMe);
        long expiresIn = jwtTokenService.getExpiresInSeconds(rememberMe);
        return new AuthResponse(token, expiresIn, rememberMe, toDto(user));
    }

    @Override
    public AuthUserDTO toDto(UserAccount user) {
        return new AuthUserDTO(
                user.getId(),
                user.getEmail(),
                user.getPhoneNumber(),
                user.getFullName(),
                user.getCreatedAt()
        );
    }

    @Override
    @Transactional
    public void logout(UserAccount user) {
        int currentVersion = user.getAuthVersion() != null ? user.getAuthVersion() : 1;
        user.setAuthVersion(currentVersion + 1);
        userAccountRepository.save(user);
    }
}
