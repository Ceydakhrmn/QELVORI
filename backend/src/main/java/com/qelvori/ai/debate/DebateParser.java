package com.qelvori.ai.debate;

import com.qelvori.ai.exception.AiUnavailableException;
import java.util.ArrayList;
import java.util.List;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Reads the model's JSON answers. Models sometimes wrap them in a code block or add a sentence around
 * them, so the first JSON object in the answer is taken. Anything required that is missing or malformed
 * is an error: a half debate is worse than none.
 */
final class DebateParser {

    private static final JsonMapper JSON = JsonMapper.builder().build();
    private static final int MAX_ROUNDS = 8;
    private static final int MAX_QUESTIONS = 3;

    private DebateParser() {
    }

    record Parsed(String coreConflict, List<DebateResponse.Round> rounds, String voriVerdict,
            List<String> suggestedQuestions, String synthesizedMarkdown) {
    }

    record Answer(String noteAResponse, String noteBResponse, String voriComment, String synthesizedMarkdown) {
    }

    static Parsed parse(String answer) {
        JsonNode root = read(answer);
        List<DebateResponse.Round> rounds = new ArrayList<>();
        for (JsonNode round : root.path("rounds")) {
            String speaker = text(round, "speaker").toUpperCase();
            String argument = text(round, "argument");
            if ((speaker.equals("A") || speaker.equals("B")) && !argument.isEmpty() && rounds.size() < MAX_ROUNDS) {
                String title = text(round, "round_title");
                rounds.add(new DebateResponse.Round(title.isEmpty() ? "Round " + (rounds.size() + 1) : title,
                        speaker, argument, text(round, "weakness_exposed")));
            }
        }
        List<String> questions = new ArrayList<>();
        for (JsonNode question : root.path("suggested_questions")) {
            String text = question.isString() ? question.asString().strip() : "";
            if (!text.isEmpty() && questions.size() < MAX_QUESTIONS) {
                questions.add(text);
            }
        }
        Parsed parsed = new Parsed(text(root, "core_conflict"), rounds, text(root, "vori_verdict"),
                List.copyOf(questions), text(root, "synthesized_markdown"));
        if (parsed.coreConflict().isEmpty() || rounds.isEmpty() || parsed.voriVerdict().isEmpty()
                || parsed.synthesizedMarkdown().isEmpty()) {
            throw unreadable();
        }
        return parsed;
    }

    static Answer parseAnswer(String answer) {
        JsonNode root = read(answer);
        Answer parsed = new Answer(text(root, "note_a_response"), text(root, "note_b_response"),
                text(root, "vori_comment"), text(root, "updated_synthesized_markdown"));
        if (parsed.noteAResponse().isEmpty() || parsed.noteBResponse().isEmpty() || parsed.voriComment().isEmpty()
                || parsed.synthesizedMarkdown().isEmpty()) {
            throw unreadable();
        }
        return parsed;
    }

    private static JsonNode read(String answer) {
        int start = answer.indexOf('{');
        int end = answer.lastIndexOf('}');
        if (start < 0 || end <= start) {
            throw unreadable();
        }
        try {
            return JSON.readTree(answer.substring(start, end + 1));
        } catch (JacksonException e) {
            throw unreadable();
        }
    }

    private static String text(JsonNode node, String field) {
        JsonNode value = node.path(field);
        return value.isString() ? value.asString().strip() : "";
    }

    private static AiUnavailableException unreadable() {
        return new AiUnavailableException("The AI's answer could not be read. Please try again.");
    }
}
