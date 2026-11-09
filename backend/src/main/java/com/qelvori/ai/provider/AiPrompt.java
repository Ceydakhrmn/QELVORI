package com.qelvori.ai.provider;

/** A system message with the rules and a user message with the request and the user's text. */
public record AiPrompt(String system, String user, int maxOutputTokens) {
}
