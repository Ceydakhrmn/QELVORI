package com.qelvori.ai.assistant;

import com.qelvori.ai.dto.AiScope;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * A question for the assistant. {@code scope} is {@link AiScope#MY_KNOWLEDGE} (the default: answer from
 * the user's notes) or {@link AiScope#GENERAL} (answer without them).
 */
public record AskRequest(
        @NotBlank(message = "question must not be blank")
        @Size(max = 2000, message = "question must be at most {max} characters")
        String question,
        AiScope scope) {

    public AiScope scopeOrDefault() {
        return scope == null ? AiScope.MY_KNOWLEDGE : scope;
    }
}
