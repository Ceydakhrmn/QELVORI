package com.qelvori.ai.cv;

import java.text.Normalizer;
import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Locale;

/**
 * Finds a job posting's keywords in a CV, the way a recruiter's search would: case does not matter, and
 * neither do dots, hyphens or accents, so "Node.js" matches "nodejs" and "Full-stack" matches "full stack".
 * The match score is the share of keywords the CV contains. The app repeats the same rules on the device
 * (cv_keywords.dart), so the score changes as the user accepts or rejects edits.
 */
final class CvKeywords {

    private CvKeywords() {
    }

    /** Percent of {@code keywords} found in {@code text}, 0 to 100. */
    static int score(String text, Collection<String> keywords) {
        if (keywords.isEmpty()) {
            return 0;
        }
        List<String> tokens = tokens(text);
        long found = keywords.stream().filter(keyword -> contains(tokens, keyword)).count();
        return (int) Math.round(100.0 * found / keywords.size());
    }

    /** The keywords that {@code text} does not contain, in their original order and spelling. */
    static List<String> missing(String text, Collection<String> keywords) {
        List<String> tokens = tokens(text);
        return keywords.stream().filter(keyword -> !contains(tokens, keyword)).toList();
    }

    static boolean contains(String text, String keyword) {
        return contains(tokens(text), keyword);
    }

    private static boolean contains(List<String> tokens, String keyword) {
        List<String> wanted = tokens(keyword);
        if (wanted.isEmpty()) {
            return false;
        }
        String joined = String.join("", wanted);
        for (int i = 0; i < tokens.size(); i++) {
            // the keyword's words in a row: "rest api" in "... built rest api services ..."
            if (i + wanted.size() <= tokens.size() && tokens.subList(i, i + wanted.size()).equals(wanted)) {
                return true;
            }
            // or written together or apart: "nodejs" and "node js", "fullstack" and "full stack"
            StringBuilder together = new StringBuilder();
            for (int j = i; j < Math.min(i + 3, tokens.size()); j++) {
                together.append(tokens.get(j));
                if (together.toString().equals(joined)) {
                    return true;
                }
            }
        }
        return false;
    }

    /**
     * Words in a comparable form: lower case, without accents, and without the dots, hyphens and
     * apostrophes inside them ("Node.js" becomes "nodejs"). "+" and "#" stay, for C++ and C#.
     */
    static List<String> tokens(String text) {
        List<String> tokens = new ArrayList<>();
        for (String part : fold(text).split("[^\\p{L}\\p{N}+#.\\-'’]+")) {
            String token = part.replaceAll("[.\\-'’]", "");
            if (!token.isEmpty()) {
                tokens.add(token);
            }
        }
        return tokens;
    }

    /** Lower case without accents: "İş" and "is" compare equal, so do "Résumé" and "resume". */
    static String fold(String text) {
        String decomposed = Normalizer.normalize(text == null ? "" : text, Normalizer.Form.NFKD);
        return decomposed.replaceAll("\\p{M}", "").toLowerCase(Locale.ROOT).replace('ı', 'i');
    }
}
