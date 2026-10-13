package com.qelvori.auth.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RegisterRequest(
        @NotBlank(message = "Email must not be blank")
        @Email(message = "Email must be a valid email address")
        @Size(max = 254, message = "Email must be at most {max} characters")
        String email,
        // BCrypt only uses the first 72 bytes, so longer passwords are rejected instead of silently truncated
        @NotBlank(message = "Password must not be blank")
        @Size(min = 8, max = 72, message = "Password must be between {min} and {max} characters")
        String password,
        @NotBlank(message = "Name must not be blank")
        @Size(max = 100, message = "Name must be at most {max} characters")
        String name) {
}
