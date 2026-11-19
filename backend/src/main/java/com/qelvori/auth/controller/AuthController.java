package com.qelvori.auth.controller;

import com.qelvori.auth.dto.AuthResponse;
import com.qelvori.auth.dto.ChangePasswordRequest;
import com.qelvori.auth.dto.LoginRequest;
import com.qelvori.auth.dto.RefreshTokenRequest;
import com.qelvori.auth.dto.RegisterRequest;
import com.qelvori.auth.dto.UserResponse;
import com.qelvori.auth.service.AuthService;
import com.qelvori.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(authService.register(request));
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest request) {
        return authService.login(request);
    }

    @PostMapping("/refresh")
    public AuthResponse refresh(@Valid @RequestBody RefreshTokenRequest request) {
        return authService.refresh(request.refreshToken());
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@Valid @RequestBody RefreshTokenRequest request) {
        authService.logout(request.refreshToken());
        return ResponseEntity.noContent().build();
    }

    /** Signs out every other device; the response carries new tokens for this one. */
    @PutMapping("/password")
    public AuthResponse changePassword(@CurrentUserId UUID userId, @Valid @RequestBody ChangePasswordRequest request) {
        return authService.changePassword(userId, request);
    }

    @GetMapping("/me")
    public UserResponse me(@CurrentUserId UUID userId) {
        return authService.me(userId);
    }
}
