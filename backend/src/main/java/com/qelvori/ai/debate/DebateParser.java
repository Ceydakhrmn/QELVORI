package com.qelvori.ai.debate;

import com.qelvori.ai.exception.AiUnavailableException;
import java.util.ArrayList;
import java.util.List;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Reads the model's JSON answer. Models sometimes wrap it in a code block or add a sentence around it,
 * so the first JSON object in the answer is taken. Anything missing or malformed is an error: a half
 * debate is worse than none.
 */
final class DebateParser {

    private static final JsonMapper JSON = JsonMapper.builder().build();
    private static final int MAX_ROUNDS = 8;

    private DebateParser() {
    }

    record Parsed(String noteAThesis, String noteBCounter, List<DebateResponse.Round> rounds, String foxVerdict,
            String synthesizedMarkdown) {
    }

    static Parsed parse(String answer) {
        int start = answer.indexOf('{');
        int end = answer.lastIndexOf('}');
        if (start < 0 || end <= start) {
            throw unreadable();
        }
        JsonNode root;
        try {
            root = JSON.readTree(answer.substring(start, end + 1));
        } catch (JacksonException e) {
            throw unreadable();
        }
        List<DebateResponse.Round> rounds = new ArrayList<>();
        for (JsonNode round : root.path("rounds")) {
            String speaker = text(round, "speaker").toUpperCase();
            String argument = text(round, "argument");
            if ((speaker.equals("A") || speaker.equals("B")) && !argument.isEmpty() && rounds.size() < MAX_ROUNDS) {
                rounds.add(new DebateResponse.Round(speaker, argument));
            }
        }
        Parsed parsed = new Parsed(text(root, "note_a_thesis"), text(root, "note_b_counter"), rounds,
                text(root, "fox_verdict"), text(root, "synthesized_markdown"));
        if (parsed.noteAThesis().isEmpty() || parsed.noteBCounter().isEmpty() || rounds.isEmpty()
                || parsed.foxVerdict().isEmpty() || parsed.synthesizedMarkdown().isEmpty()) {
            throw unreadable();
        }
        return parsed;
    }

    private static String text(JsonNode node, String field) {
        JsonNode value = node.path(field);
        return value.isString() ? value.asString().strip() : "";
    }

    private static AiUnavailableException unreadable() {
        return new AiUnavailableException("The AI's answer could not be read. Please try again.");
    }
}
