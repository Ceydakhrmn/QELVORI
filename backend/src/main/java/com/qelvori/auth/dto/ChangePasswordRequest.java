package com.qelvori.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ChangePasswordRequest(
        @NotBlank(message = "Current password must not be blank")
        String currentPassword,
        // same limits as at registration: BCrypt only uses the first 72 bytes
        @NotBlank(message = "New password must not be blank")
        @Size(min = 8, max = 72, message = "Password must be between {min} and {max} characters")
        String newPassword) {
}
