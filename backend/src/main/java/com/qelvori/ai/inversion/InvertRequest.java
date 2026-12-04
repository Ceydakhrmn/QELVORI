package com.qelvori.ai.inversion;

import jakarta.validation.constraints.Size;

/**
 * The note's title and Markdown text. A guest, whose notes are only on the device, must send them; a
 * signed-in user may leave the body out, since the note is read from the server by its id.
 */
public record InvertRequest(
        @Size(max = 255, message = "title must be at most {max} characters") String title,
        @Size(max = 100000, message = "content must be at most {max} characters") String content) {
}
