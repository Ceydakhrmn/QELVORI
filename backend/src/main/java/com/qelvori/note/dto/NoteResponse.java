package com.qelvori.note.dto;

import com.qelvori.note.entity.Note;
import com.qelvori.tag.dto.TagResponse;
import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

/** {@code deletedAt} is only set for notes in the trash. */
public record NoteResponse(
        UUID id,
        String title,
        String content,
        UUID folderId,
        List<TagResponse> tags,
        boolean favorite,
        boolean archived,
        Instant createdAt,
        Instant updatedAt,
        Instant deletedAt,
        // the idea incubator: null when the note is not incubating, 0..3 otherwise (3 = done)
        Integer incubationStage,
        Instant lastIncubatedAt,
        Instant nextIncubationAt) {

    public static NoteResponse from(Note note) {
        return new NoteResponse(
                note.getId(),
                note.getTitle(),
                note.getContent(),
                note.getFolderId(),
                note.getTags().stream()
                        .map(TagResponse::from)
                        .sorted(Comparator.comparing(TagResponse::name, String.CASE_INSENSITIVE_ORDER))
                        .toList(),
                note.isFavorite(),
                note.isArchived(),
                note.getCreatedAt(),
                note.getUpdatedAt(),
                note.getDeletedAt(),
                note.getIncubationStage(),
                note.getLastIncubatedAt(),
                note.getNextIncubationAt());
    }
}
