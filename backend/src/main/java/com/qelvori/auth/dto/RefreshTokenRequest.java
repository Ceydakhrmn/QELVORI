package com.qelvori.auth.dto;

import jakarta.validation.constraints.NotBlank;

/** Used by both refresh and logout. */
public record RefreshTokenRequest(@NotBlank(message = "Refresh token must not be blank") String refreshToken) {
}
