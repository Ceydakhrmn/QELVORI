package com.qelvori.ai.cv;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Places the AI's suggested edits in the CV and applies them. A suggestion counts only if its original
 * text is really in the CV, so nothing the CV does not say can slip in. The text is found even when its
 * spaces and line breaks differ from the CV's (PDF and DOCX text often breaks lines mid-sentence), and
 * curly quotes and dashes count as their plain forms.
 */
public final class CvEdits {

    private CvEdits() {
    }

    /** Where {@code original} is in {@code cv}: [start, end) in the CV's own characters, or null. */
    public record Span(int start, int end) {
        public boolean overlaps(Span other) {
            return start < other.end && other.start < end;
        }
    }

    public static Span locate(String cv, String original) {
        String needle = collapse(original).text().strip();
        if (needle.isEmpty()) {
            return null;
        }
        Collapsed haystack = collapse(cv);
        int at = haystack.text().indexOf(needle);
        if (at < 0) {
            return null;
        }
        int start = haystack.origin()[at];
        int end = haystack.origin()[at + needle.length() - 1] + 1;
        return new Span(start, end);
    }

    /** The CV with each edit's span replaced by its new text; spans must not overlap. */
    static String apply(String cv, List<CvTailorResponse.CvEdit> edits) {
        List<CvTailorResponse.CvEdit> ordered = new ArrayList<>(edits);
        ordered.sort(Comparator.comparingInt(CvTailorResponse.CvEdit::start).reversed());
        StringBuilder out = new StringBuilder(cv);
        for (CvTailorResponse.CvEdit edit : ordered) {
            out.replace(edit.start(), edit.end(), edit.suggestedText());
        }
        return out.toString();
    }

    /** True when the two texts differ only in spacing, quotes or dashes. */
    static boolean sameText(String a, String b) {
        return collapse(a).text().strip().equals(collapse(b).text().strip());
    }

    /** The text with every run of whitespace as one space, and where each character came from. */
    private record Collapsed(String text, int[] origin) {
    }

    private static Collapsed collapse(String text) {
        StringBuilder out = new StringBuilder(text.length());
        int[] origin = new int[text.length()];
        boolean inSpace = false;
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (Character.isWhitespace(c) || c == ' ') {
                if (!inSpace) {
                    origin[out.length()] = i;
                    out.append(' ');
                    inSpace = true;
                }
                continue;
            }
            inSpace = false;
            origin[out.length()] = i;
            out.append(plain(c));
        }
        return new Collapsed(out.toString(), origin);
    }

    private static char plain(char c) {
        return switch (c) {
            case '‘', '’' -> '\'';
            case '“', '”' -> '"';
            case '–', '—' -> '-';
            default -> c;
        };
    }
}
