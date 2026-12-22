package com.qelvori.ai.dto;

public enum AiOperation {
    SUMMARIZE("Summarize the text, keeping its meaning and the important details."),
    SHORT_SUMMARY("Summarize the text as briefly as possible, in one or two sentences."),
    EXTRACT_MAIN_IDEA("State the main idea of the text in one or a few sentences."),
    BULLET_POINTS("Turn the text into a concise Markdown bullet list of its key points."),
    REWRITE("Rewrite the text in different words while keeping the meaning."),
    IMPROVE("Make the text more professional: fix grammar and spelling, improve word choice and flow, "
            + "keep the meaning."),
    SIMPLIFY("Rewrite the text so it is easier to understand, using simple words and short sentences."),
    EXPAND("Expand the text with more detail and explanation, keeping its style."),
    CONTINUE_WRITING("Continue writing from where the text ends, in the same style, tone and language. "
            + "Return only the new continuation, not the original text."),
    EXPLAIN("Explain the text clearly, as if to someone learning the topic. If it is code, explain what "
            + "it does."),
    DEBATE("Set two notes against each other and write a synthesis (the Idea Arena)."),
    INCUBATE("Add the next layer to an incubating idea (problem and audience, challenges, first steps)."),
    INVERT("Invert the note's logical polarity: the Opposite Universe."),
    CV_TAILOR("Tune a CV to a job posting with surgical edits (CV Tailor)."),
    STRESS_TEST("Critique a note as a demanding persona: the Stress Test."),
    STRESS_JUDGE("Judge the user's answers to a Stress Test's critiques."),
    GAP_SCAN("Find the topics a folder's notes never cover: ghost notes."),
    GHOST_DRAFT("Write a draft note for a ghost note from the user's answers."),
    DEBATE_ASK("Answer the user's question to an Idea Arena debate from both notes' side."),
    ASK("Answer the question about the text. Base the answer on the text; if the text does not contain "
            + "the answer, say so briefly and then answer from general knowledge, making clear which is which.");

    private final String instruction;

    AiOperation(String instruction) {
        this.instruction = instruction;
    }

    public String instruction() {
        return instruction;
    }
}
