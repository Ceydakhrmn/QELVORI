package com.qelvori.ai.debate;

/** Each note defends itself against the user's question, Vori comments and the synthesis is updated. */
public record DebateAskResponse(
        String noteAResponse,
        String noteBResponse,
        String voriComment,
        String updatedSynthesizedMarkdown,
        String provider,
        String model) {
}
