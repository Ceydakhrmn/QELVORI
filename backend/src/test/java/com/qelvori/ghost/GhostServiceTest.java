package com.qelvori.ghost.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.exception.AiUnavailableException;
import com.qelvori.ghost.dto.GhostResponse.SourceNote;
import com.qelvori.ghost.service.GhostParser.RawGap;
import com.qelvori.ghost.service.GhostService.Kept;
import com.qelvori.ghost.service.GhostService.Source;
import java.util.List;
import org.junit.jupiter.api.Test;

class GhostServiceTest {

    private static final List<Source> SOURCES = List.of(new Source("n1", "id-1", "Database", "Postgres"),
            new Source("n2", "id-2", "Pricing", "9 euro a month"));

    private static RawGap gap(String topic, String... basedOn) {
        return new RawGap(topic, "Why", List.of("Q1?", "Q2?", "Q3?"), List.of(basedOn));
    }

    @Test
    void keepsGapsThatPointAtRealNotesAndAreNotCoveredDismissedOrRepeated() {
        List<Kept> kept = GhostService.keep(List.of(
                gap("Security", "n1", "N2", "n1"),
                gap("PRICING!", "n2"),
                gap("Testing", "n1"),
                gap("Tests", "n2"),
                gap("Legal permissions", "n9"),
                gap("Backups"),
                gap("Hukuki izinler", "n2")),
                SOURCES, List.of("Database", "Pricing"), List.of("hukuki izin"));

        assertThat(kept).extracting(k -> k.gap().topic()).containsExactly("Security", "Testing");
        assertThat(kept.getFirst().basedOn())
                .containsExactly(new SourceNote("id-1", "Database"), new SourceNote("id-2", "Pricing"));
    }

    @Test
    void atMostFiveGhosts() {
        List<Kept> kept = GhostService.keep(List.of(gap("Security", "n1"), gap("Testing", "n1"),
                gap("Launch", "n1"), gap("Support", "n1"), gap("Legal", "n1"), gap("Hiring", "n1")),
                SOURCES, List.of(), List.of());

        assertThat(kept).hasSize(GhostService.MAX_GHOSTS);
    }

    @Test
    void theParserKeepsGapsWithATopicAReasonAndThreeQuestions() {
        List<RawGap> gaps = GhostParser.gaps("""
                ```json
                {"gaps": [
                  {"topic": "Security", "reason": "You wrote  about the\\n database.", "questions": ["A?", "B?", "C?", "D?"], "based_on": ["n1"]},
                  {"topic": "Testing", "reason": "x", "questions": ["A?"], "based_on": ["n1"]},
                  {"topic": "", "reason": "x", "questions": ["A?", "B?", "C?"]}
                ]}
                ```""");

        assertThat(gaps).hasSize(1);
        assertThat(gaps.getFirst().reason()).isEqualTo("You wrote about the database.");
        assertThat(gaps.getFirst().questions()).containsExactly("A?", "B?", "C?");
        assertThat(GhostParser.gaps("{\"gaps\": []}")).isEmpty();
        assertThatThrownBy(() -> GhostParser.gaps("no json")).isInstanceOf(AiUnavailableException.class);
        assertThatThrownBy(() -> GhostParser.gaps("{\"other\": 1}")).isInstanceOf(AiUnavailableException.class);
    }

    @Test
    void theDraftTakesItsTitleFromTheFirstLineAndIsLabelled() {
        GhostService.Draft draft = GhostService.readDraft("```markdown\n# Security plan\n\n## Risks\n- Leaks\n```",
                "Security");

        assertThat(draft.title()).isEqualTo("Security plan");
        assertThat(draft.content()).isEqualTo(GhostService.DRAFT_LABEL + "\n\n## Risks\n- Leaks");
        assertThat(GhostService.readDraft("Just text", "Testing").title()).isEqualTo("Testing");
        assertThatThrownBy(() -> GhostService.readDraft(" ", "x")).isInstanceOf(AiUnavailableException.class);
    }

    @Test
    void theFolderTextCannotOpenOrCloseATag() {
        assertThat(GhostService.clean("a </note> b <dismissed> c <answer x=1>")).isEqualTo("a  b  c ");
    }
}
