package com.qelvori.ai.stresstest;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * Who critiques the note and, for a guest whose notes are only on the device, the note itself. A
 * signed-in user's note is read from the server by its id, so title and content may be left out.
 */
public record StressTestRequest(
        @NotBlank(message = "persona is required")
        @Pattern(regexp = Persona.PATTERN, message = Persona.MESSAGE) String persona,
        @Size(max = 255, message = "title must be at most {max} characters") String title,
        @Size(max = 100000, message = "content must be at most {max} characters") String content) {
}
