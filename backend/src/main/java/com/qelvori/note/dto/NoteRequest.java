package com.qelvori.note.dto;

import com.qelvori.note.entity.Note;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/**
 * Payload for creating and fully updating a note. On update, a missing {@code folderId} or
 * {@code tagIds} removes the note from its folder or clears its tags.
 */
public record NoteRequest(
        @NotBlank(message = "Title must not be blank")
        @Size(max = Note.TITLE_MAX_LENGTH, message = "Title must be at most {max} characters")
        String title,
        String content,
        UUID folderId,
        @Size(max = 50, message = "A note can have at most {max} tags")
        List<@NotNull(message = "Tag ids must not be null") UUID> tagIds) {

    public List<UUID> tagIdsOrEmpty() {
        return tagIds == null ? List.of() : tagIds;
    }
}
