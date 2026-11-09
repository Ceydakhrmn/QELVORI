package com.qelvori.ai.provider;

/** Token counts are {@code null} when the provider does not report them. */
public record AiCompletion(String content, String provider, String model, Integer inputTokens, Integer outputTokens) {
}
