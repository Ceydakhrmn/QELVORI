package com.qelvori.note.entity;

import com.qelvori.tag.entity.Tag;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EntityListeners;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.JoinTable;
import jakarta.persistence.ManyToMany;
import jakarta.persistence.Table;
import java.time.Duration;
import java.time.Instant;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;
import org.hibernate.annotations.BatchSize;
import org.springframework.data.annotation.CreatedDate;
import org.springframework.data.annotation.LastModifiedDate;
import org.springframework.data.jpa.domain.support.AuditingEntityListener;

@Entity
@Table(name = "notes")
@EntityListeners(AuditingEntityListener.class)
public class Note {

    public static final int TITLE_MAX_LENGTH = 200;

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    /** Optional; set to {@code null} by the database when the folder is deleted. */
    @Column(name = "folder_id")
    private UUID folderId;

    // loaded in batches so a page of notes needs one extra query, not one per note
    @ManyToMany
    @JoinTable(name = "note_tags",
            joinColumns = @JoinColumn(name = "note_id"),
            inverseJoinColumns = @JoinColumn(name = "tag_id"))
    @BatchSize(size = 100)
    private Set<Tag> tags = new HashSet<>();

    @Column(nullable = false, length = TITLE_MAX_LENGTH)
    private String title;

    /** Original Markdown content; stored as-is, never as rendered HTML. */
    @Column(columnDefinition = "text")
    private String content;

    @Column(name = "is_favorite", nullable = false)
    private boolean favorite;

    @Column(name = "is_archived", nullable = false)
    private boolean archived;

    /** Set while the note is in the trash; {@code null} for active notes. */
    @Column(name = "deleted_at")
    private Instant deletedAt;

    @CreatedDate
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @LastModifiedDate
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    /** {@code null} when the note is not incubating; otherwise how many layers it has (3 = done). */
    @Column(name = "incubation_stage")
    private Integer incubationStage;

    @Column(name = "last_incubated_at")
    private Instant lastIncubatedAt;

    /** When the next layer is due; {@code null} when none is (not incubating, or done). */
    @Column(name = "next_incubation_at")
    private Instant nextIncubationAt;

    /** How many layers an incubation adds. */
    public static final int INCUBATION_STAGES = 3;

    protected Note() {
        // for JPA
    }

    public Note(UUID userId, String title, String content) {
        this.userId = userId;
        this.title = title;
        this.content = content;
    }

    public void update(String title, String content) {
        this.title = title;
        this.content = content;
    }

    public void organize(UUID folderId, Set<Tag> tags) {
        this.folderId = folderId;
        this.tags.clear();
        this.tags.addAll(tags);
    }

    public void setFavorite(boolean favorite) {
        this.favorite = favorite;
    }

    public void setArchived(boolean archived) {
        this.archived = archived;
    }

    public void moveToTrash(Instant now) {
        this.deletedAt = now;
    }

    public void restoreFromTrash() {
        this.deletedAt = null;
    }

    /** Appends an incubation layer to the content and moves to the next stage. */
    public void addIncubationLayer(String layer, Instant now, Duration interval) {
        int stage = incubationStage == null ? 1 : incubationStage + 1;
        this.content = (content == null ? "" : content.stripTrailing()) + "\n\n---\n\n" + layer.strip() + "\n";
        this.incubationStage = stage;
        this.lastIncubatedAt = now;
        this.nextIncubationAt = stage >= INCUBATION_STAGES ? null : now.plus(interval);
    }

    /** Stops incubating; the layers added so far stay in the content. */
    public void stopIncubation() {
        this.incubationStage = null;
        this.lastIncubatedAt = null;
        this.nextIncubationAt = null;
    }

    public boolean isIncubating() {
        return incubationStage != null && incubationStage < INCUBATION_STAGES;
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

    public Set<Tag> getTags() {
        return tags;
    }

    public String getTitle() {
        return title;
    }

    public String getContent() {
        return content;
    }

    public boolean isFavorite() {
        return favorite;
    }

    public boolean isArchived() {
        return archived;
    }

    public Instant getDeletedAt() {
        return deletedAt;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }

    public Integer getIncubationStage() {
        return incubationStage;
    }

    public Instant getLastIncubatedAt() {
        return lastIncubatedAt;
    }

    public Instant getNextIncubationAt() {
        return nextIncubationAt;
    }
}
