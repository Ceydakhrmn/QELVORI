package com.qelvori.ai.cv;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;

class CvKeywordsTest {

    @Test
    void caseAndPunctuationDoNotMatter() {
        assertThat(CvKeywords.contains("Built services with NodeJS.", "Node.js")).isTrue();
        assertThat(CvKeywords.contains("Built services with Node.js, Express", "nodejs")).isTrue();
        assertThat(CvKeywords.contains("Built services with node js", "Node.js")).isTrue();
        assertThat(CvKeywords.contains("Designed REST APIs and a REST API gateway", "rest api")).isTrue();
        assertThat(CvKeywords.contains("A full stack developer", "Full-stack")).isTrue();
        assertThat(CvKeywords.contains("CI/CD pipelines on GitHub Actions", "CI/CD")).isTrue();
        assertThat(CvKeywords.contains("Skills: C++, C#, Go", "C++")).isTrue();
        assertThat(CvKeywords.contains("Skills: C#, Go", "C#")).isTrue();
    }

    @Test
    void wholeWordsOnly() {
        assertThat(CvKeywords.contains("Five years of JavaScript", "Java")).isFalse();
        assertThat(CvKeywords.contains("Skills: C, Go", "C++")).isFalse();
        assertThat(CvKeywords.contains("Restful services", "REST")).isFalse();
    }

    @Test
    void accentsAndTurkishLettersFold() {
        assertThat(CvKeywords.contains("İLERİ DÜZEY İngilizce", "ileri düzey ingilizce")).isTrue();
        assertThat(CvKeywords.contains("Résumé writing", "resume")).isTrue();
        assertThat(CvKeywords.tokens("Node.js, İş-Analizi")).containsExactly("nodejs", "isanalizi");
    }

    @Test
    void theScoreIsTheShareOfKeywordsFound() {
        List<String> keywords = List.of("Java", "Spring Boot", "PostgreSQL");
        String cv = "Java developer. Built Spring Boot services.";

        assertThat(CvKeywords.score(cv, keywords)).isEqualTo(67);
        assertThat(CvKeywords.missing(cv, keywords)).containsExactly("PostgreSQL");
        assertThat(CvKeywords.score(cv + " Tuned PostgreSQL queries.", keywords)).isEqualTo(100);
        assertThat(CvKeywords.score(cv, List.of())).isZero();
    }
}
