package com.qelvori.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record ResetPasswordRequest(
        @NotBlank(message = "Email must not be blank")
        @Size(max = 254, message = "Email must be at most {max} characters")
        String email,
        @NotBlank(message = "Code must not be blank")
        @Pattern(regexp = "\\d{6}", message = "Code must be 6 digits")
        String code,
        // same limits as at registration: BCrypt only uses the first 72 bytes
        @NotBlank(message = "New password must not be blank")
        @Size(min = 8, max = 72, message = "Password must be between {min} and {max} characters")
        String newPassword) {
}
