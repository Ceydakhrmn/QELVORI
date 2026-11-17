package com.qelvori.ai.assistant;

import com.qelvori.ai.dto.AiScope;
import java.util.List;
import java.util.UUID;

/**
 * The assistant's answer. {@code sources} are the user's notes the answer is based on, in the order the
 * answer cites them; empty for {@link AiScope#GENERAL} or when nothing in the notes matched.
 * {@code provider} and {@code model} are {@code null} when no AI was needed.
 */
public record AskResponse(String answer, AiScope scope, List<Source> sources, String provider, String model) {

    public record Source(UUID id, String title) {
    }
}
