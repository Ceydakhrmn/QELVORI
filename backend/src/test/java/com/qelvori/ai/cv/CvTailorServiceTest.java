package com.qelvori.ai.cv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.exception.AiUnavailableException;
import com.qelvori.ai.provider.AiCompletion;
import org.junit.jupiter.api.Test;

class CvTailorServiceTest {

    static final String CV = """
            # Ceyda Kahraman

            ## Summary

            Backend developer who builds reliable web services.

            ## Experience

            - Wrote services in Java for the payments
              team and cut response time by 40%.
            - Mentored two interns.

            ## Skills

            Python, Docker, Java, Spring Boot""";

    static final String ANSWER = """
            ```json
            {"role": "Backend Engineer (Java)",
             "keywords": ["Java", "Spring Boot", "REST API", "Kubernetes", "java", "Node.js"],
             "edits": [
              {"section": "summary", "original_text": "Backend developer who builds reliable web services.",
               "suggested_text": "Java backend developer who builds reliable REST API services.",
               "reason": "The posting asks for REST API work in Java."},
              {"section": "Work experience", "original_text": "Wrote services in Java for the payments team and cut response time by 40%.",
               "suggested_text": "- Built Java REST API services for the payments team, cutting response time by 40%.",
               "reason": "Uses the posting's REST API wording."},
              {"section": "Experience", "original_text": "Ran Kubernetes clusters for 200 services.",
               "suggested_text": "Ran Kubernetes clusters.", "reason": "Invented."},
              {"section": "Experience", "original_text": "for the payments team",
               "suggested_text": "for payments", "reason": "Overlaps the second edit."},
              {"section": "Skills", "original_text": "Mentored two interns.",
               "suggested_text": "Mentored  two interns.", "reason": "No real change."},
              {"section": "Technical skills", "original_text": "Python, Docker, Java, Spring Boot",
               "suggested_text": "Java, Spring Boot, Docker, Python", "reason": "Puts the posting's stack first."}
             ],
             "ats_warnings": ["Skills are rated with stars; list them as plain text.",
               "The CV has no link to GitHub or live projects."]}
            ```""";

    @Test
    void onlyRealSurgicalEditsAreKept() {
        CvTailorResponse response = CvTailorService.build(CV, new AiCompletion(ANSWER, "gemini", "flash", 1, 1));

        assertThat(response.extractedJobSummary().role()).isEqualTo("Backend Engineer (Java)");
        // "java" repeats "Java"
        assertThat(response.extractedJobSummary().keywords())
                .containsExactly("Java", "Spring Boot", "REST API", "Kubernetes", "Node.js");
        assertThat(response.edits()).extracting(CvTailorResponse.CvEdit::section)
                .containsExactly("Summary", "Experience", "Skills");
        CvTailorResponse.CvEdit bullet = response.edits().get(1);
        // the CV's own text, line break included, and the bullet marker is not doubled
        assertThat(bullet.originalText())
                .isEqualTo("Wrote services in Java for the payments\n  team and cut response time by 40%.");
        assertThat(bullet.suggestedText())
                .isEqualTo("Built Java REST API services for the payments team, cutting response time by 40%.");
        assertThat(CV.substring(bullet.start(), bullet.end())).isEqualTo(bullet.originalText());
        assertThat(response.originalCvMarkdown()).isEqualTo(CV);
    }

    @Test
    void theTailoredCvChangesOnlyTheEditedPlacesAndTheScoreRises() {
        CvTailorResponse response = CvTailorService.build(CV, new AiCompletion(ANSWER, "gemini", "flash", 1, 1));

        assertThat(response.tailoredFullMarkdown()).isEqualTo("""
                # Ceyda Kahraman

                ## Summary

                Java backend developer who builds reliable REST API services.

                ## Experience

                - Built Java REST API services for the payments team, cutting response time by 40%.
                - Mentored two interns.

                ## Skills

                Java, Spring Boot, Docker, Python""");
        // Java and Spring Boot of 5, then REST API too
        assertThat(response.matchScoreBefore()).isEqualTo(40);
        assertThat(response.matchScoreAfter()).isEqualTo(60);
        assertThat(response.missingKeywords()).containsExactly("Kubernetes", "Node.js");
        assertThat(response.provider()).isEqualTo("gemini");
    }

    @Test
    void atsWarningsComeBackAsWritten() {
        CvTailorResponse response = CvTailorService.build(CV, new AiCompletion(ANSWER, "gemini", "flash", 1, 1));

        assertThat(response.atsWarnings()).containsExactly(
                "Skills are rated with stars; list them as plain text.",
                "The CV has no link to GitHub or live projects.");
    }

    @Test
    void anAnswerWithoutAtsWarningsHasNone() {
        String answer = "{\"role\": \"Dev\", \"keywords\": [\"Java\"], \"edits\": []}";

        assertThat(CvTailorService.build(CV, new AiCompletion(answer, "g", "m", 1, 1)).atsWarnings()).isEmpty();
    }

    @Test
    void atsWarningsAreAtMostSixShortAndDistinct() {
        String longWarning = "word ".repeat(80).strip();
        String answer = """
                {"role": "Dev", "keywords": ["Java"], "edits": [],
                 "ats_warnings": ["Remove the photo.", "  remove   the PHOTO. ", "", 7, "%s",
                   "Two", "Three", "Four", "Five", "Six", "Seven"]}""".formatted(longWarning);

        var warnings = CvTailorService.build(CV, new AiCompletion(answer, "g", "m", 1, 1)).atsWarnings();

        assertThat(warnings).hasSize(CvTailorParser.MAX_WARNINGS);
        assertThat(warnings.get(0)).isEqualTo("Remove the photo.");
        assertThat(warnings.get(1)).endsWith("…").hasSizeLessThanOrEqualTo(CvTailorParser.MAX_WARNING_CHARS);
        assertThat(warnings).containsSubsequence("Two", "Five").doesNotContain("Six", "Seven");
    }

    @Test
    void anEditThatUpgradesATechnologyTheCvNeverNamesIsDropped() {
        String cv = """
                ## Experience
                - Built REST services with Java and Spring for a payments team.
                - Wrote reports in SQL.

                ## Skills
                Java, Spring, SQL""";
        String answer = """
                {"role": "Backend Developer", "keywords": ["Java", "Spring Boot", "PostgreSQL", "REST API", "Docker"],
                 "edits": [
                  {"section": "Experience",
                   "original_text": "Built REST services with Java and Spring for a payments team.",
                   "suggested_text": "Built REST API services with Java and Spring Boot for a payments team.",
                   "reason": "Spring Boot is not in the CV."},
                  {"section": "Experience", "original_text": "Wrote reports in SQL.",
                   "suggested_text": "Wrote reports in PostgreSQL.", "reason": "SQL is not PostgreSQL."},
                  {"section": "Experience",
                   "original_text": "Built REST services with Java and Spring for a payments team.",
                   "suggested_text": "Built REST API services with Java and Spring for a payments team.",
                   "reason": "Uses the posting's term for the same work."},
                  {"section": "Skills", "original_text": "Java, Spring, SQL", "suggested_text": "Java, SQL, Spring",
                   "reason": "Reorders only."}
                 ]}""";

        CvTailorResponse response = CvTailorService.build(cv, new AiCompletion(answer, "g", "m", 1, 1));

        assertThat(response.edits()).extracting(CvTailorResponse.CvEdit::suggestedText).containsExactly(
                "Built REST API services with Java and Spring for a payments team.", "Java, SQL, Spring");
        assertThat(response.tailoredFullMarkdown()).doesNotContain("Spring Boot", "PostgreSQL");
        assertThat(response.missingKeywords()).contains("Spring Boot", "PostgreSQL");
    }

    @Test
    void aTechnologyAddedToAnotherLineIsDroppedWhenTheCvOnlyNamesAPartOfIt() {
        String cv = """
                ## Summary
                Backend developer building REST services.

                ## Experience
                - Wrote reports for the finance team.

                ## Skills
                Java, Spring, SQL""";
        String answer = """
                {"role": "Backend Developer", "keywords": ["Java", "Spring Boot", "PostgreSQL", "JavaScript", "REST API"],
                 "edits": [
                  {"section": "Summary", "original_text": "Backend developer building REST services.",
                   "suggested_text": "Backend developer building REST services with Spring Boot.",
                   "reason": "The CV says Spring only in its skills."},
                  {"section": "Experience", "original_text": "Wrote reports for the finance team.",
                   "suggested_text": "Wrote PostgreSQL reports for the finance team.", "reason": "SQL is not PostgreSQL."},
                  {"section": "Experience", "original_text": "Wrote reports for the finance team.",
                   "suggested_text": "Wrote JavaScript reports for the finance team.", "reason": "Java is not JavaScript."},
                  {"section": "Summary", "original_text": "Backend developer building REST services.",
                   "suggested_text": "Java backend developer building REST API services.",
                   "reason": "Uses the posting's term for the same work."}
                 ]}""";

        CvTailorResponse response = CvTailorService.build(cv, new AiCompletion(answer, "g", "m", 1, 1));

        assertThat(response.edits()).extracting(CvTailorResponse.CvEdit::suggestedText)
                .containsExactly("Java backend developer building REST API services.");
        assertThat(response.tailoredFullMarkdown()).doesNotContain("Spring Boot", "PostgreSQL", "JavaScript");
        assertThat(response.missingKeywords()).containsExactly("Spring Boot", "PostgreSQL", "JavaScript");
        // only REST API is gained, so the upgrades never raise the score: Java of 5, then REST API too
        assertThat(response.matchScoreBefore()).isEqualTo(20);
        assertThat(response.matchScoreAfter()).isEqualTo(40);
    }

    @Test
    void anUpgradeCheckLooksAtTheWholeCv() {
        String cv = "## Summary\nBackend developer.\n\n## Skills\nSpring, SQL";
        CvTailorResponse.CvEdit edit = new CvTailorResponse.CvEdit("e1", "Summary", "Backend developer.",
                "Backend developer with Spring Boot.", "", 13, 31);

        assertThat(CvTailorService.upgradesTechnology(cv, edit, java.util.List.of("Spring Boot"))).isTrue();
        // the CV already names it, so it is the person's own experience
        assertThat(CvTailorService.upgradesTechnology(cv + ", Spring Boot", edit, java.util.List.of("Spring Boot")))
                .isFalse();
        // a generic word on top of a term the CV has is not an upgrade
        CvTailorResponse.CvEdit api = new CvTailorResponse.CvEdit("e2", "Summary", "Backend developer.",
                "Backend developer of SQL services.", "", 13, 31);
        assertThat(CvTailorService.upgradesTechnology(cv, api, java.util.List.of("SQL services"))).isFalse();
    }

    @Test
    void theInstructionsAskForImpactAndForbidSilentUpgrades() {
        assertThat(CvTailorService.SYSTEM).contains(
                "XYZ formula", "Spring is not Spring Boot", "React is not Next.js", "No \"I\", \"me\" or \"my\"",
                "[X% faster]", "ats_warnings", "Never invent");
    }

    @Test
    void anAnswerWithoutKeywordsCannotBeUsed() {
        assertThatThrownBy(() -> CvTailorService.build(CV, new AiCompletion("{\"edits\": []}", "g", "m", 1, 1)))
                .isInstanceOf(AiUnavailableException.class);
        assertThatThrownBy(() -> CvTailorService.build(CV, new AiCompletion("Sorry, no.", "g", "m", 1, 1)))
                .isInstanceOf(AiUnavailableException.class);
    }

    @Test
    void picturesAreKnownByTheirFirstBytes() {
        assertThat(CvTailorService.imageType(new byte[] {(byte) 0x89, 'P', 'N', 'G', 13, 10, 26, 10, 0}))
                .isEqualTo("image/png");
        assertThat(CvTailorService.imageType(new byte[] {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0})).isEqualTo("image/jpeg");
        assertThat(CvTailorService.imageType("RIFF0000WEBPVP8 ".getBytes())).isEqualTo("image/webp");
        assertThat(CvTailorService.imageType("%PDF-1.7".getBytes())).isNull();
    }
}
