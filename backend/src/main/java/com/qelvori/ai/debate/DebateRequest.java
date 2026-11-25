package com.qelvori.ai.debate;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/**
 * Two notes to set against each other. For each note a signed-in user sends either its id or its title
 * and text (a note not saved on the server); a guest, whose notes are only on the device, always sends
 * the text.
 */
public record DebateRequest(UUID noteAId, UUID noteBId, @Valid NoteText noteA, @Valid NoteText noteB) {

    /** A note's title and Markdown text, for a note that is not on the server. */
    public record NoteText(
            @Size(max = 255, message = "title must be at most {max} characters") String title,
            @NotBlank(message = "content must not be blank")
            @Size(max = 100000, message = "content must be at most {max} characters") String content) {
    }
}
