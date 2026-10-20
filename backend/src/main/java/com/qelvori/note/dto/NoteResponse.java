package com.qelvori.note.dto;

import com.qelvori.note.entity.Note;
import java.time.Instant;
import java.util.UUID;

/** {@code deletedAt} is only set for notes in the trash. */
public record NoteResponse(
        UUID id,
        String title,
        String content,
        boolean favorite,
        boolean archived,
        Instant createdAt,
        Instant updatedAt,
        Instant deletedAt) {

    public static NoteResponse from(Note note) {
        return new NoteResponse(
                note.getId(),
                note.getTitle(),
                note.getContent(),
                note.isFavorite(),
                note.isArchived(),
                note.getCreatedAt(),
                note.getUpdatedAt(),
                note.getDeletedAt());
    }
}
