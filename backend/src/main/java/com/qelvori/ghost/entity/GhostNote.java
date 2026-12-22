package com.qelvori.ghost.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;

/** A topic missing from a folder, shown as a translucent card among its notes. */
@Entity
@Table(name = "ghost_notes")
public class GhostNote {

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    @Column(name = "folder_id", nullable = false, updatable = false)
    private UUID folderId;

    @Column(nullable = false, length = 100, updatable = false)
    private String topic;

    @Column(name = "topic_key", nullable = false, length = 200, updatable = false)
    private String topicKey;

    @Column(nullable = false, length = 500, updatable = false)
    private String reason;

    @Column(nullable = false, updatable = false)
    private String questions;

    @Column(name = "based_on", nullable = false, updatable = false)
    private String basedOn;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private GhostStatus status;

    @Column(name = "filled_note_id")
    private UUID filledNoteId;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected GhostNote() {
        // for JPA
    }

    public GhostNote(UUID userId, UUID folderId, String topic, String topicKey, String reason, List<String> questions,
            List<UUID> basedOn, Instant createdAt) {
        this.id = UUID.randomUUID();
        this.userId = userId;
        this.folderId = folderId;
        this.topic = topic;
        this.topicKey = topicKey;
        this.reason = reason;
        this.questions = String.join("\n", questions);
        this.basedOn = String.join(",", basedOn.stream().map(UUID::toString).toList());
        this.status = GhostStatus.OPEN;
        this.createdAt = createdAt;
    }

    public void dismiss() {
        this.status = GhostStatus.DISMISSED;
    }

    public void fill(UUID noteId) {
        this.status = GhostStatus.FILLED;
        this.filledNoteId = noteId;
    }

    public UUID getId() {
        return id;
    }

    public UUID getUserId() {
        return userId;
    }

    public UUID getFolderId() {
        return folderId;
    }

    public String getTopic() {
        return topic;
    }

    public String getTopicKey() {
        return topicKey;
    }

    public String getReason() {
        return reason;
    }

    public List<String> getQuestions() {
        return questions.isEmpty() ? List.of() : List.of(questions.split("\n"));
    }

    public List<UUID> getBasedOn() {
        return basedOn.isEmpty() ? List.of() : Arrays.stream(basedOn.split(",")).map(UUID::fromString).toList();
    }

    public GhostStatus getStatus() {
        return status;
    }

    public UUID getFilledNoteId() {
        return filledNoteId;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
