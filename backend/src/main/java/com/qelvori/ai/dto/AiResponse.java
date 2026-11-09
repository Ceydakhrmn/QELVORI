package com.qelvori.ai.dto;

/** The AI's answer. Nothing is saved to the note: the client shows it as a preview first. */
public record AiResponse(String content, AiScope scope, AiOperation operation, String provider, String model) {
}
