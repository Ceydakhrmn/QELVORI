package com.qelvori.ai.cv;

import com.qelvori.ai.exception.AiUnavailableException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Reads the AI's JSON answer: the role, the keywords and the suggested edits, as written. */
final class CvTailorParser {

    private static final JsonMapper JSON = JsonMapper.builder().build();

    static final int MAX_KEYWORDS = 20;

    static final int MAX_WARNINGS = 6;

    /** A warning is one short sentence; a longer one is cut at a word. */
    static final int MAX_WARNING_CHARS = 200;

    private CvTailorParser() {
    }

    record Suggestion(String section, String originalText, String suggestedText, String reason) {
    }

    record Answer(String role, List<String> keywords, List<Suggestion> suggestions, List<String> atsWarnings) {
    }

    static Answer parse(String answer) {
        JsonNode root = read(answer == null ? "" : answer);
        // the same keyword twice ("Node.js", "nodejs") counts once
        Map<String, String> keywords = new LinkedHashMap<>();
        for (JsonNode keyword : root.path("keywords")) {
            String value = keyword.isString() ? keyword.asString().strip() : "";
            String key = String.join(" ", CvKeywords.tokens(value));
            if (!key.isEmpty() && keywords.size() < MAX_KEYWORDS) {
                keywords.putIfAbsent(key, value);
            }
        }
        if (keywords.isEmpty()) {
            throw unreadable();
        }
        List<Suggestion> suggestions = new ArrayList<>();
        for (JsonNode edit : root.path("edits")) {
            suggestions.add(new Suggestion(section(text(edit, "section")), text(edit, "original_text"),
                    text(edit, "suggested_text"), text(edit, "reason")));
        }
        String role = text(root, "role");
        return new Answer(role.isEmpty() ? "The role in the posting" : role, List.copyOf(keywords.values()),
                suggestions, warnings(root.path("ats_warnings")));
    }

    /** At most six short, distinct warnings; an answer without them has none. */
    static List<String> warnings(JsonNode node) {
        Map<String, String> warnings = new LinkedHashMap<>();
        for (JsonNode warning : node) {
            String value = warning.isString() ? warning.asString().strip().replaceAll("\\s+", " ") : "";
            if (value.length() > MAX_WARNING_CHARS) {
                int cut = value.lastIndexOf(' ', MAX_WARNING_CHARS - 1);
                value = value.substring(0, cut > 0 ? cut : MAX_WARNING_CHARS - 1).strip() + "…";
            }
            if (!value.isEmpty() && warnings.size() < MAX_WARNINGS) {
                warnings.putIfAbsent(CvKeywords.fold(value), value);
            }
        }
        return List.copyOf(warnings.values());
    }

    /** One of Summary, Experience, Projects, Skills or Other. */
    static String section(String value) {
        String folded = CvKeywords.fold(value);
        if (folded.contains("summar") || folded.contains("profile") || folded.contains("about")
                || folded.contains("ozet")) {
            return "Summary";
        }
        if (folded.contains("experience") || folded.contains("work") || folded.contains("deneyim")) {
            return "Experience";
        }
        if (folded.contains("project") || folded.contains("proje")) {
            return "Projects";
        }
        if (folded.contains("skill") || folded.contains("yetenek") || folded.contains("beceri")) {
            return "Skills";
        }
        return "Other";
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
