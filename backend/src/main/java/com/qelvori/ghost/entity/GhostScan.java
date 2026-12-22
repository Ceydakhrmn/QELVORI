package com.qelvori.ghost.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/** The last gap scan of a folder, so the app can tell the folder changed since then. */
@Entity
@Table(name = "ghost_scans")
public class GhostScan {

    @Id
    @Column(name = "folder_id", nullable = false, updatable = false)
    private UUID folderId;

    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    @Column(nullable = false, length = 64)
    private String fingerprint;

    @Column(name = "scanned_at", nullable = false)
    private Instant scannedAt;

    protected GhostScan() {
        // for JPA
    }

    public GhostScan(UUID folderId, UUID userId, String fingerprint, Instant scannedAt) {
        this.folderId = folderId;
        this.userId = userId;
        this.fingerprint = fingerprint;
        this.scannedAt = scannedAt;
    }

    /** After a scan, or after a draft filled a gap (that is not a change the scan missed). */
    public void update(String fingerprint, Instant scannedAt) {
        this.fingerprint = fingerprint;
        if (scannedAt != null) {
            this.scannedAt = scannedAt;
        }
    }

    public UUID getFolderId() {
        return folderId;
    }

    public String getFingerprint() {
        return fingerprint;
    }

    public Instant getScannedAt() {
        return scannedAt;
    }
}
