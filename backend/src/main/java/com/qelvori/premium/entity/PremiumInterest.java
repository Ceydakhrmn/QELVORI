package com.qelvori.premium.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/** A user who asked to be told when Premium launches, and the screen they asked from. */
@Entity
@Table(name = "premium_interest")
public class PremiumInterest {

    @Id
    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    @Column(length = 50, updatable = false)
    private String source;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected PremiumInterest() {
        // for JPA
    }

    public PremiumInterest(UUID userId, String source, Instant createdAt) {
        this.userId = userId;
        this.source = source;
        this.createdAt = createdAt;
    }

    public UUID getUserId() {
        return userId;
    }

    public String getSource() {
        return source;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
