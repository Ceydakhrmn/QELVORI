package com.qelvori.ghost.service;

import com.qelvori.ai.exception.AiUnavailableException;
import java.util.ArrayList;
import java.util.List;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Reads the AI's JSON answer to a gap scan, as written; the service decides which gaps to keep. */
final class GhostParser {

    private static final JsonMapper JSON = JsonMapper.builder().build();

    static final int MAX_TOPIC_CHARS = 60;
    static final int MAX_REASON_CHARS = 300;
    static final int MAX_QUESTION_CHARS = 200;

    private GhostParser() {
    }

    record RawGap(String topic, String reason, List<String> questions, List<String> basedOn) {
    }

    /** The gaps with a topic, a reason and at least three questions; the first three questions are kept. */
    static List<RawGap> gaps(String answer) {
        JsonNode gaps = read(answer).path("gaps");
        if (!gaps.isArray()) {
            throw unreadable();
        }
        List<RawGap> result = new ArrayList<>();
        for (JsonNode gap : gaps) {
            String topic = text(gap, "topic");
            String reason = cut(text(gap, "reason"), MAX_REASON_CHARS);
            List<String> questions = new ArrayList<>();
            for (JsonNode question : gap.path("questions")) {
                String value = question.isString() ? cut(oneLine(question.asString()), MAX_QUESTION_CHARS) : "";
                if (!value.isEmpty() && questions.size() < 3) {
                    questions.add(value);
                }
            }
            List<String> basedOn = new ArrayList<>();
            for (JsonNode ref : gap.path("based_on")) {
                if (ref.isString() && !ref.asString().isBlank()) {
                    basedOn.add(ref.asString().strip());
                }
            }
            if (!topic.isEmpty() && topic.length() <= MAX_TOPIC_CHARS && !reason.isEmpty() && questions.size() == 3) {
                result.add(new RawGap(topic, reason, questions, basedOn));
            }
        }
        return result;
    }

    static String cut(String value, int max) {
        String text = oneLine(value);
        if (text.length() <= max) {
            return text;
        }
        int at = text.lastIndexOf(' ', max - 1);
        return text.substring(0, at > 0 ? at : max - 1).strip() + "…";
    }

    private static String oneLine(String value) {
        return value == null ? "" : value.replaceAll("\\s+", " ").strip();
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
        return value.isString() ? oneLine(value.asString()) : "";
    }

    static AiUnavailableException unreadable() {
        return new AiUnavailableException("The AI's answer could not be read. Please try again.");
    }
}
