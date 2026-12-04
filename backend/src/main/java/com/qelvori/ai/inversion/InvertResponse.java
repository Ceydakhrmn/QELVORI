package com.qelvori.ai.inversion;

/**
 * The opposite universe of a note. {@code invertedMarkdown} starts with a "# " title line; {@code title}
 * is that line's text, ready to be used when the result is saved as a new note.
 */
public record InvertResponse(String sourceTitle, String title, String invertedMarkdown, String provider,
        String model) {
}
