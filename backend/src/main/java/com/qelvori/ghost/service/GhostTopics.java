package com.qelvori.ghost.service;

import java.text.Normalizer;
import java.util.Collection;
import java.util.Locale;
import java.util.Set;
import java.util.TreeSet;

/**
 * Compares topics the way a person would: case, accents, punctuation, word order, small words and plural
 * or "-ing" endings do not matter, so "Security", "security!", "Güvenlik" vs "guvenlik", "Tests" and
 * "Testing", or "Legal permissions" and "permission, legal" count as the same topic.
 */
public final class GhostTopics {

    /** Small words that do not change the topic, in English and Turkish. */
    private static final Set<String> SMALL_WORDS = Set.of("a", "an", "the", "and", "or", "of", "for", "to", "in",
            "on", "with", "your", "our", "my", "ve", "ile", "icin", "bir", "veya", "ya", "da", "de");

    private GhostTopics() {
    }

    /** The topic's words in a comparable form, sorted and without repeats. */
    public static Set<String> words(String topic) {
        Set<String> words = new TreeSet<>();
        for (String part : fold(topic).split("[^\\p{L}\\p{N}]+")) {
            if (!part.isEmpty() && !SMALL_WORDS.contains(part)) {
                words.add(stem(part));
            }
        }
        return words;
    }

    /** The comparable form as one string, stored with each ghost. */
    public static String key(String topic) {
        String key = String.join(" ", words(topic));
        return key.length() <= 200 ? key : key.substring(0, 200);
    }

    /** Whether two topics are the same, or one is a narrower form of the other ("Security" and "Security testing"). */
    public static boolean sameTopic(Collection<String> a, Collection<String> b) {
        return !a.isEmpty() && !b.isEmpty() && (a.containsAll(b) || b.containsAll(a));
    }

    /** Whether a note titled {@code title} already covers {@code topic}: the title has all of its words. */
    public static boolean coveredBy(Collection<String> topic, String title) {
        return !topic.isEmpty() && words(title).containsAll(topic);
    }

    static String stem(String word) {
        if (word.length() > 6 && (word.endsWith("lari") || word.endsWith("leri"))) {
            return word.substring(0, word.length() - 4);
        }
        if (word.length() > 5 && (word.endsWith("lar") || word.endsWith("ler"))) {
            return word.substring(0, word.length() - 3);
        }
        if (word.length() > 5 && word.endsWith("ing")) {
            return word.substring(0, word.length() - 3);
        }
        if (word.length() > 4 && word.endsWith("ies")) {
            return word.substring(0, word.length() - 3) + "y";
        }
        if (word.length() > 4 && (word.endsWith("sses") || word.endsWith("ches") || word.endsWith("shes"))) {
            return word.substring(0, word.length() - 2);
        }
        if (word.length() > 3 && word.endsWith("s") && !word.endsWith("ss") && !word.endsWith("us")) {
            return word.substring(0, word.length() - 1);
        }
        return word;
    }

    /** Lower case without accents: "Güvenlik" and "guvenlik" compare equal, so do "İzin" and "izin". */
    static String fold(String text) {
        String decomposed = Normalizer.normalize(text == null ? "" : text, Normalizer.Form.NFKD);
        return decomposed.replaceAll("\\p{M}", "").toLowerCase(Locale.ROOT).replace('ı', 'i');
    }
}
