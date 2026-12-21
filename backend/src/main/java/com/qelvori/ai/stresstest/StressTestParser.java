package com.qelvori.ai.stresstest;

import com.qelvori.ai.exception.AiUnavailableException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Reads the AI's JSON answers: the critiques as written, and the verdicts on the user's answers. */
final class StressTestParser {

    private static final JsonMapper JSON = JsonMapper.builder().build();

    /** A comment or a verdict note is a few sentences; a longer one is cut at a word. */
    static final int MAX_COMMENT_CHARS = 400;

    private StressTestParser() {
    }

    record RawCritique(String quote, String comment) {
    }

    record RawVerdict(String verdict, String note) {
    }

    static List<RawCritique> critiques(String answer) {
        List<RawCritique> critiques = new ArrayList<>();
        for (JsonNode critique : read(answer).path("critiques")) {
            String quote = text(critique, "quote");
            String comment = cut(text(critique, "comment"));
            if (!quote.isEmpty() && !comment.isEmpty()) {
                critiques.add(new RawCritique(quote, comment));
            }
        }
        return critiques;
    }

    /** Verdicts by critique id; anything other than resolved or partly counts as open. */
    static Map<String, RawVerdict> verdicts(String answer) {
        Map<String, RawVerdict> verdicts = new LinkedHashMap<>();
        for (JsonNode verdict : read(answer).path("verdicts")) {
            String id = text(verdict, "id");
            if (!id.isEmpty()) {
                verdicts.putIfAbsent(id, new RawVerdict(verdict(text(verdict, "verdict")), cut(text(verdict, "note"))));
            }
        }
        return verdicts;
    }

    static String verdict(String value) {
        String folded = value.toLowerCase(Locale.ROOT);
        if (folded.startsWith("resolved")) {
            return StressTestService.RESOLVED;
        }
        if (folded.startsWith("partly") || folded.startsWith("partial")) {
            return StressTestService.PARTLY;
        }
        return StressTestService.OPEN;
    }

    static String cut(String value) {
        String text = value.replaceAll("\\s+", " ").strip();
        if (text.length() <= MAX_COMMENT_CHARS) {
            return text;
        }
        int at = text.lastIndexOf(' ', MAX_COMMENT_CHARS - 1);
        return text.substring(0, at > 0 ? at : MAX_COMMENT_CHARS - 1).strip() + "…";
    }

    private static JsonNode read(String answer) {
        String text = answer == null ? "" : answer;
        int start = text.indexOf('{');
        int end = text.lastIndexOf('}');
        if (start < 0 || end <= start) {
            throw unreadable();
        }
        try {
            return JSON.readTree(text.substring(start, end + 1));
        } catch (JacksonException e) {
            throw unreadable();
        }
    }

    private static String text(JsonNode node, String field) {
        JsonNode value = node.path(field);
        return value.isString() ? value.asString().strip() : "";
    }

    static AiUnavailableException unreadable() {
        return new AiUnavailableException("The AI's answer could not be read. Please try again.");
    }
}
