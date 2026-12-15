package com.qelvori.premium.dto;

import jakarta.validation.constraints.Pattern;

/** Where the user asked from: {@code profile} or {@code daily_limit}; optional. */
public record PremiumInterestRequest(
        @Pattern(regexp = "profile|daily_limit", message = "must be profile or daily_limit") String source) {
}
