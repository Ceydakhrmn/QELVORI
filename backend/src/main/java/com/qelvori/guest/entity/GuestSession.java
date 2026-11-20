package com.qelvori.guest.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** An anonymous 7-day guest. Only the AI quota is kept here; the guest's notes never leave the device. */
@Entity
@Table(name = "guest_sessions")
public class GuestSession {

    @Id
    private UUID id;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "expires_at", nullable = false, updatable = false)
    private Instant expiresAt;

    @Column(name = "ip_hash", nullable = false, updatable = false, length = 64)
    private String ipHash;

    @Column(name = "daily_ai_count", nullable = false)
    private int dailyAiCount;

    @Column(name = "ai_count_date")
    private LocalDate aiCountDate;

    protected GuestSession() {
        // for JPA
    }

    public GuestSession(UUID id, Instant createdAt, Instant expiresAt, String ipHash) {
        this.id = id;
        this.createdAt = createdAt;
        this.expiresAt = expiresAt;
        this.ipHash = ipHash;
    }

    public boolean isActive(Instant now) {
        return now.isBefore(expiresAt);
    }

    /** AI requests made on [today]; a count from an earlier day no longer counts. */
    public int aiUsedOn(LocalDate today) {
        return today.equals(aiCountDate) ? dailyAiCount : 0;
    }

    public UUID getId() {
        return id;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getExpiresAt() {
        return expiresAt;
    }
}
