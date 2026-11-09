package com.qelvori.ai.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/**
 * {@code selectedText} is required for {@link AiScope#SELECTED_TEXT}, {@code noteId} for
 * {@link AiScope#CURRENT_NOTE} and {@code question} for {@link AiOperation#ASK}.
 * {@code instruction} is an optional extra wish such as "make it more formal".
 */
public record AiRequest(
        @NotNull(message = "scope is required") AiScope scope,
        @NotNull(message = "operation is required") AiOperation operation,
        UUID noteId,
        String selectedText,
        @Size(max = 2000, message = "question must be at most {max} characters") String question,
        @Size(max = 500, message = "instruction must be at most {max} characters") String instruction) {
}
