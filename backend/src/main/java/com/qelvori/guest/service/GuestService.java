package com.qelvori.guest.service;

import com.qelvori.guest.dto.GuestResponse;
import com.qelvori.guest.entity.GuestSession;
import com.qelvori.guest.exception.GuestExpiredException;
import com.qelvori.guest.exception.GuestLimitException;
import com.qelvori.guest.repository.GuestSessionRepository;
import com.qelvori.security.JwtService;
import java.nio.charset.StandardCharsets;
import java.security.InvalidKeyException;
import java.security.NoSuchAlgorithmException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import java.util.UUID;
import java.util.function.Supplier;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Anonymous 7-day guests. A guest gets a token for the AI endpoints only, with a small daily quota that
 * the server keeps, so clearing the app does not reset it. New guests are limited per IP address.
 */
@Service
public class GuestService {

    public static final Duration TRIAL = Duration.ofDays(7);
    public static final int DAILY_AI_LIMIT = 3;
    public static final int NEW_GUESTS_PER_IP_PER_DAY = 3;

    private final GuestSessionRepository repository;
    private final JwtService jwtService;
    private final Clock clock;
    private final byte[] ipHashKey;

    public GuestService(GuestSessionRepository repository, JwtService jwtService, Clock clock,
            @Value("${app.jwt.secret}") String secret) {
        this.repository = repository;
        this.jwtService = jwtService;
        this.clock = clock;
        // a keyed hash: the stored value cannot be turned back into an IP address by trying them all
        this.ipHashKey = ("guest-ip:" + secret).getBytes(StandardCharsets.UTF_8);
    }

    @Transactional
    public GuestResponse start(String ipAddress) {
        Instant now = clock.instant().truncatedTo(ChronoUnit.MICROS);
        String ipHash = hash(ipAddress);
        if (repository.countByIpHashAndCreatedAtGreaterThanEqual(ipHash, now.minus(Duration.ofDays(1)))
                >= NEW_GUESTS_PER_IP_PER_DAY) {
            throw new GuestLimitException(GuestLimitException.NEW_GUESTS,
                    "Too many guest sessions from this network today. Create a free account to continue.");
        }
        GuestSession guest = repository.save(new GuestSession(UUID.randomUUID(), now, now.plus(TRIAL), ipHash));
        String token = jwtService.createGuestToken(guest.getId(), guest.getCreatedAt(), guest.getExpiresAt());
        return new GuestResponse(guest.getId(), token, guest.getCreatedAt(), guest.getExpiresAt(), DAILY_AI_LIMIT, 0);
    }

    /**
     * Runs [aiCall] if the guest still has an AI request left today; the request is given back when the
     * call fails. Not one transaction: the AI call can take a while and holds no database lock.
     */
    public <T> T withAiRequest(UUID guestId, Supplier<T> aiCall) {
        Instant now = clock.instant();
        LocalDate today = today();
        if (repository.takeAiRequest(guestId, today, now, DAILY_AI_LIMIT) == 0) {
            GuestSession guest = repository.findById(guestId).orElseThrow(GuestExpiredException::new);
            if (!guest.isActive(now)) {
                throw new GuestExpiredException();
            }
            throw new GuestLimitException(GuestLimitException.AI, "You have used your " + DAILY_AI_LIMIT
                    + " AI requests for today. Create a free account for more.");
        }
        try {
            return aiCall.get();
        } catch (RuntimeException e) {
            repository.giveBackAiRequest(guestId, today);
            throw e;
        }
    }

    @Transactional(readOnly = true)
    public int aiUsedToday(UUID guestId) {
        GuestSession guest = repository.findById(guestId).orElseThrow(GuestExpiredException::new);
        if (!guest.isActive(clock.instant())) {
            throw new GuestExpiredException();
        }
        return guest.aiUsedOn(today());
    }

    private LocalDate today() {
        return LocalDate.ofInstant(clock.instant(), ZoneOffset.UTC);
    }

    private String hash(String ipAddress) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(ipHashKey, "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal(String.valueOf(ipAddress).getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException | InvalidKeyException e) {
            throw new IllegalStateException("HmacSHA256 not available", e);
        }
    }
}
