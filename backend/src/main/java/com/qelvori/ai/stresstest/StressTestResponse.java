package com.qelvori.ai.stresstest;

import java.util.List;

/**
 * The persona's critiques, each anchored to a passage of the note: {@code quote} is the passage as the
 * note writes it and [{@code start}, {@code end}) its place in the note's text. {@code score} is the
 * resilience score before any answer, so 0.
 */
public record StressTestResponse(String sourceTitle, String persona, List<Critique> critiques, int score,
        String provider, String model) {

    public record Critique(String id, String quote, int start, int end, String comment) {
    }
}
