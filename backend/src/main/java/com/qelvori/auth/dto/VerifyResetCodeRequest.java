package com.qelvori.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record VerifyResetCodeRequest(
        @NotBlank(message = "Email must not be blank")
        @Size(max = 254, message = "Email must be at most {max} characters")
        String email,
        @NotBlank(message = "Code must not be blank")
        @Pattern(regexp = "\\d{6}", message = "Code must be 6 digits")
        String code) {
}
