package com.qelvori.auth.service;

import com.qelvori.auth.entity.RefreshToken;
import com.qelvori.auth.exception.InvalidRefreshTokenException;
import com.qelvori.auth.repository.RefreshTokenRepository;
import com.qelvori.security.JwtProperties;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Opaque, single-use refresh tokens. Each refresh rotates the token; presenting an already
 * revoked token is treated as theft and revokes every session of that user.
 */
@Service
public class RefreshTokenService {

    private static final int TOKEN_BYTES = 32;

    private final RefreshTokenRepository refreshTokenRepository;
    private final JwtProperties properties;
    private final Clock clock;
    private final SecureRandom secureRandom = new SecureRandom();

    public RefreshTokenService(RefreshTokenRepository refreshTokenRepository, JwtProperties properties, Clock clock) {
        this.refreshTokenRepository = refreshTokenRepository;
        this.properties = properties;
        this.clock = clock;
    }

    /** Creates a new refresh token for the user and returns its raw value (shown to the client once). */
    @Transactional
    public String issue(UUID userId) {
        byte[] bytes = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(bytes);
        String rawToken = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        Instant now = clock.instant();
        refreshTokenRepository.save(new RefreshToken(userId, hash(rawToken), now, now.plus(properties.refreshTokenTtl())));
        return rawToken;
    }

    /** Revokes the given token and returns its owner. The caller issues the replacement pair. */
    @Transactional(noRollbackFor = InvalidRefreshTokenException.class)
    public UUID consume(String rawToken) {
        Instant now = clock.instant();
        RefreshToken token = refreshTokenRepository.findByTokenHash(hash(rawToken))
                .orElseThrow(InvalidRefreshTokenException::new);
        if (token.getRevokedAt() != null) {
            // reuse of a rotated token: someone else may hold it, so end all sessions
            refreshTokenRepository.revokeAllForUser(token.getUserId(), now);
            throw new InvalidRefreshTokenException();
        }
        if (!token.isActive(now)) {
            throw new InvalidRefreshTokenException();
        }
        token.revoke(now);
        return token.getUserId();
    }

    /** Ends every session of the user. */
    @Transactional
    public void revokeAll(UUID userId) {
        refreshTokenRepository.revokeAllForUser(userId, clock.instant());
    }

    /** Idempotent: unknown or already revoked tokens are ignored. */
    @Transactional
    public void revoke(String rawToken) {
        refreshTokenRepository.findByTokenHash(hash(rawToken)).ifPresent(token -> token.revoke(clock.instant()));
    }

    private static String hash(String rawToken) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256").digest(rawToken.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(digest);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 not available", e);
        }
    }
}
