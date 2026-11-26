package com.qelvori.ai.debate;

import java.util.List;

/**
 * The debate between two notes: the core conflict, the rounds back and forth (each exposing a weakness
 * of the other side), Vori's verdict, follow-up questions the user can ask and a new note that brings
 * the two together. Nothing is saved; the app offers to save the synthesis.
 */
public record DebateResponse(
        String noteATitle,
        String noteBTitle,
        String coreConflict,
        List<Round> rounds,
        String voriVerdict,
        List<String> suggestedQuestions,
        String synthesizedMarkdown,
        String provider,
        String model) {

    /**
     * One round: {@code speaker} ("A" or "B") makes {@code argument} and {@code weaknessExposed} names
     * the gap it found in the other note (empty when there is none).
     */
    public record Round(String roundTitle, String speaker, String argument, String weaknessExposed) {
    }
}
