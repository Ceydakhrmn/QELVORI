package com.qelvori.auth.service;

import com.qelvori.auth.dto.AuthResponse;
import com.qelvori.auth.dto.ChangePasswordRequest;
import com.qelvori.auth.dto.LoginRequest;
import com.qelvori.auth.dto.ResetPasswordRequest;
import com.qelvori.auth.dto.RegisterRequest;
import com.qelvori.auth.dto.UserResponse;
import com.qelvori.auth.exception.EmailAlreadyUsedException;
import com.qelvori.auth.exception.InvalidCredentialsException;
import com.qelvori.auth.exception.InvalidRefreshTokenException;
import com.qelvori.auth.exception.InvalidResetCodeException;
import com.qelvori.auth.exception.WrongPasswordException;
import com.qelvori.security.JwtService;
import com.qelvori.user.entity.User;
import com.qelvori.user.exception.UserNotFoundException;
import com.qelvori.user.repository.UserRepository;
import java.util.Locale;
import java.util.Optional;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

    private static final String TOKEN_TYPE = "Bearer";

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final RefreshTokenService refreshTokenService;
    private final PasswordResetService passwordResetService;
    // compared against when the email is unknown, so both failure paths take similar time
    private final String dummyPasswordHash;

    public AuthService(UserRepository userRepository, PasswordEncoder passwordEncoder, JwtService jwtService,
            RefreshTokenService refreshTokenService, PasswordResetService passwordResetService) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.refreshTokenService = refreshTokenService;
        this.passwordResetService = passwordResetService;
        this.dummyPasswordHash = passwordEncoder.encode(UUID.randomUUID().toString());
    }

    @Transactional
    public AuthResponse register(RegisterRequest request) {
        String email = normalizeEmail(request.email());
        if (userRepository.existsByEmail(email)) {
            throw new EmailAlreadyUsedException();
        }
        User user;
        try {
            user = userRepository.saveAndFlush(
                    new User(email, passwordEncoder.encode(request.password()), request.name().strip()));
        } catch (DataIntegrityViolationException e) {
            // a concurrent registration with the same email won the race
            throw new EmailAlreadyUsedException();
        }
        return issueTokens(user);
    }

    @Transactional
    public AuthResponse login(LoginRequest request) {
        Optional<User> user = userRepository.findByEmail(normalizeEmail(request.email()));
        String hash = user.map(User::getPasswordHash).orElse(dummyPasswordHash);
        if (!passwordEncoder.matches(request.password(), hash) || user.isEmpty()) {
            throw new InvalidCredentialsException();
        }
        return issueTokens(user.get());
    }

    // keep the session revocation done on token reuse even though the request fails
    @Transactional(noRollbackFor = InvalidRefreshTokenException.class)
    public AuthResponse refresh(String refreshToken) {
        UUID userId = refreshTokenService.consume(refreshToken);
        return issueTokens(findUser(userId));
    }

    @Transactional
    public void logout(String refreshToken) {
        refreshTokenService.revoke(refreshToken);
    }

    /**
     * Changes the password, signs out every other device, and returns new tokens for this one.
     */
    @Transactional
    public AuthResponse changePassword(UUID userId, ChangePasswordRequest request) {
        User user = findUser(userId);
        if (!passwordEncoder.matches(request.currentPassword(), user.getPasswordHash())) {
            throw new WrongPasswordException();
        }
        user.changePassword(passwordEncoder.encode(request.newPassword()));
        refreshTokenService.revokeAll(userId);
        return issueTokens(user);
    }

    /** Resets a forgotten password with the emailed code and signs this device in. */
    @Transactional(noRollbackFor = InvalidResetCodeException.class)
    public AuthResponse resetPassword(ResetPasswordRequest request) {
        return issueTokens(passwordResetService.reset(request.email(), request.code(), request.newPassword()));
    }

    @Transactional(readOnly = true)
    public UserResponse me(UUID userId) {
        return UserResponse.from(findUser(userId));
    }

    private AuthResponse issueTokens(User user) {
        return new AuthResponse(
                jwtService.createAccessToken(user),
                refreshTokenService.issue(user.getId()),
                TOKEN_TYPE,
                jwtService.accessTokenTtlSeconds(),
                UserResponse.from(user));
    }

    private User findUser(UUID userId) {
        return userRepository.findById(userId).orElseThrow(() -> new UserNotFoundException(userId));
    }

    private static String normalizeEmail(String email) {
        return email.strip().toLowerCase(Locale.ROOT);
    }
}
