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

    @Override
    @Transactional
    public AuthResponse register(RegisterRequest request) {
        String username = request.getUsername().trim().toLowerCase(Locale.ROOT);
        String email = (request.getEmail() != null && !request.getEmail().isBlank())
                ? request.getEmail().trim().toLowerCase(Locale.ROOT)
                : null;
        String fullName = request.getFullName().trim();
        boolean rememberMe = Boolean.TRUE.equals(request.getRememberMe());

        if (userAccountRepository.existsByUsernameIgnoreCase(username)) {
            throw new AppException(ErrorCode.CONFLICT, "Tên đăng nhập đã được sử dụng");
        }
        if (email != null && userAccountRepository.existsByEmailIgnoreCase(email)) {
            throw new AppException(ErrorCode.CONFLICT, "Email đã được đăng ký");
        }

        UserAccount user = new UserAccount();
        user.setId(UUID.randomUUID().toString());
        user.setUsername(username);
        user.setEmail(email);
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
        String identifier = request.getIdentifier().trim().toLowerCase(Locale.ROOT);
        boolean rememberMe = Boolean.TRUE.equals(request.getRememberMe());

        UserAccount user = userAccountRepository.findByUsernameIgnoreCase(identifier)
                .or(() -> userAccountRepository.findByEmailIgnoreCase(identifier))
                .orElseThrow(() -> new AppException(
                        ErrorCode.BAD_REQUEST,
                        "Tên đăng nhập/email hoặc mật khẩu không đúng"
                ));

        if (!passwordHashService.matches(request.getPassword(), user.getPasswordHash())) {
            throw new AppException(
                    ErrorCode.BAD_REQUEST,
                    "Tên đăng nhập/email hoặc mật khẩu không đúng"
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
                user.getUsername(),
                user.getEmail(),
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
