package com.qelvori.ai.provider;

/**
 * A system message with the rules and a user message with the request and the user's text. An optional
 * {@code image} goes with the user message; providers then use their image-reading model.
 */
public record AiPrompt(String system, String user, int maxOutputTokens, AiImage image) {

    public AiPrompt(String system, String user, int maxOutputTokens) {
        this(system, user, maxOutputTokens, null);
    }
}
