package com.qelvori.note.dto;

import com.qelvori.note.entity.Note;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Payload for creating and fully updating a note. */
public record NoteRequest(
        @NotBlank(message = "Title must not be blank")
        @Size(max = Note.TITLE_MAX_LENGTH, message = "Title must be at most {max} characters")
        String title,
        String content) {
}
