package com.qelvori.ghost.dto;

import com.qelvori.ghost.entity.GhostNote;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

/**
 * A ghost note: a topic the folder's notes never cover, why Vori thinks so, three starting questions and the
 * notes it was inferred from. {@code status} is open, dismissed or filled; a guest's ghosts have no folder id.
 */
public record GhostResponse(UUID id, UUID folderId, String topic, String reason, List<String> questions,
        List<SourceNote> basedOn, String status, Instant createdAt) {

    /** A note the gap was inferred from; a guest's note ids are the device's own. */
    public record SourceNote(String id, String title) {
    }

    public static GhostResponse from(GhostNote ghost, List<SourceNote> basedOn) {
        return new GhostResponse(ghost.getId(), ghost.getFolderId(), ghost.getTopic(), ghost.getReason(),
                ghost.getQuestions(), basedOn, ghost.getStatus().name().toLowerCase(Locale.ROOT),
                ghost.getCreatedAt());
    }
}
