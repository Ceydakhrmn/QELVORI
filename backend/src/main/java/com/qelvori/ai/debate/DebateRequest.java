package com.qelvori.ai.debate;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/**
 * Two notes to set against each other. A signed-in user sends the notes' ids; a guest, whose notes are
 * only on the device, sends their title and text instead.
 */
public record DebateRequest(UUID noteAId, UUID noteBId, @Valid NoteText noteA, @Valid NoteText noteB) {

    /** A note's title and Markdown text, for guests. */
    public record NoteText(
            @Size(max = 255, message = "title must be at most {max} characters") String title,
            @NotBlank(message = "content must not be blank")
            @Size(max = 100000, message = "content must be at most {max} characters") String content) {
    }
}
