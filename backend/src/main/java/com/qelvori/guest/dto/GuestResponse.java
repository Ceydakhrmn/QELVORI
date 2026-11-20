package com.qelvori.guest.dto;

import java.time.Instant;
import java.util.UUID;

/**
 * A new guest. {@code guestToken} works only for the AI endpoints and stops working at {@code expiresAt};
 * there is no refresh token.
 */
public record GuestResponse(
        UUID guestId,
        String guestToken,
        Instant createdAt,
        Instant expiresAt,
        int aiDailyLimit,
        int aiUsedToday) {
}
