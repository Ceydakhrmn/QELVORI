package com.qelvori.ai.cv;

import java.util.List;

/**
 * The CV tuned to one job posting. {@code edits} are the suggestions the user accepts or rejects one by
 * one; {@code start} and {@code end} place each one in {@code originalCvMarkdown}, the CV as the server
 * read it (also from an uploaded file or a note). {@code tailoredFullMarkdown} is that CV with every
 * suggestion applied, and nothing else changed. Scores are the percent of the posting's keywords the CV
 * contains before and after. {@code atsWarnings} are short notes on what in the CV goes against today's CV
 * and applicant tracking system practice (form, cliches, structure), which no edit fixes; often empty.
 */
public record CvTailorResponse(
        JobSummary extractedJobSummary,
        int matchScoreBefore,
        int matchScoreAfter,
        List<String> missingKeywords,
        List<CvEdit> edits,
        String originalCvMarkdown,
        String tailoredFullMarkdown,
        List<String> atsWarnings,
        String provider,
        String model) {

    /** The role the posting is for and the keywords it asks for. */
    public record JobSummary(String role, List<String> keywords) {
    }

    /** One surgical change: which section, the CV's exact text, the new text and why. */
    public record CvEdit(String id, String section, String originalText, String suggestedText, String reason,
            int start, int end) {
    }
}
