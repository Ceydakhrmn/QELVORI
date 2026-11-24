package com.qelvori.ai.debate;

import java.util.List;

/**
 * The debate between two notes: each note's position, the arguments back and forth, the fox's verdict
 * and a new note that brings the two together. Nothing is saved; the app offers to save the synthesis.
 */
public record DebateResponse(
        String noteATitle,
        String noteBTitle,
        String noteAThesis,
        String noteBCounter,
        List<Round> rounds,
        String foxVerdict,
        String synthesizedMarkdown,
        String provider,
        String model) {

    /** One turn of the debate; {@code speaker} is "A" or "B". */
    public record Round(String speaker, String argument) {
    }
}
