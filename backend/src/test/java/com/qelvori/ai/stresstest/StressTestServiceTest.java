package com.qelvori.ai.stresstest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.exception.AiUnavailableException;
import com.qelvori.ai.stresstest.StressTestParser.RawCritique;
import java.util.List;
import org.junit.jupiter.api.Test;

class StressTestServiceTest {

    private static final String NOTE = "# Coffee app\n\nWe will reach   10k users\nin the first month.\n"
            + "Servers cost almost nothing.\nPeople love coffee.";

    @Test
    void aPassageIsFoundEvenWhenItsSpacesAndLineBreaksDiffer() {
        List<StressTestResponse.Critique> critiques = StressTestService.anchor(NOTE,
                List.of(new RawCritique("We will reach 10k users in the first month.", "From where?")));

        assertThat(critiques).hasSize(1);
        StressTestResponse.Critique critique = critiques.getFirst();
        assertThat(critique.id()).isEqualTo("c1");
        assertThat(NOTE.substring(critique.start(), critique.end()))
                .isEqualTo("We will reach   10k users\nin the first month.");
        // the quote is the note's own text, so the app can highlight it as it is
        assertThat(critique.quote()).isEqualTo(NOTE.substring(critique.start(), critique.end()));
    }

    @Test
    void aPassageThatIsNotInTheNoteIsDropped() {
        List<StressTestResponse.Critique> critiques = StressTestService.anchor(NOTE, List.of(
                new RawCritique("We have a signed deal with a big chain.", "Made up"),
                new RawCritique("Servers cost almost nothing.", "They do not.")));

        assertThat(critiques).extracting(StressTestResponse.Critique::comment).containsExactly("They do not.");
    }

    @Test
    void critiquesAreInNoteOrderWithoutOverlapsAndAtMostSix() {
        List<StressTestResponse.Critique> critiques = StressTestService.anchor(NOTE, List.of(
                new RawCritique("People love coffee.", "Everyone? Prove it."),
                new RawCritique("Servers cost almost nothing.", "Costs"),
                new RawCritique("cost almost", "Same passage again")));

        assertThat(critiques).extracting(StressTestResponse.Critique::comment)
                .containsExactly("Costs", "Everyone? Prove it.");
        assertThat(critiques).extracting(StressTestResponse.Critique::id).containsExactly("c1", "c2");

        String longNote = "a1 a2 a3 a4 a5 a6 a7 a8";
        List<RawCritique> many = List.of("a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8").stream()
                .map(q -> new RawCritique(q, "why " + q)).toList();
        assertThat(StressTestService.anchor(longNote, many)).hasSize(StressTestService.MAX_CRITIQUES);
    }

    @Test
    void theScoreComesFromTheVerdicts() {
        assertThat(StressTestService.score(List.of())).isZero();
        assertThat(StressTestService.score(List.of("open", "open"))).isZero();
        assertThat(StressTestService.score(List.of("resolved", "resolved"))).isEqualTo(100);
        assertThat(StressTestService.score(List.of("resolved", "partly", "open"))).isEqualTo(50);
        assertThat(StressTestService.score(List.of("resolved", "partly", "partly"))).isEqualTo(67);
    }

    @Test
    void verdictsAreReadAndAnythingElseIsOpen() {
        var verdicts = StressTestParser.verdicts("""
                Here you go:
                {"verdicts": [
                  {"id": "c1", "verdict": "Resolved", "note": "Clear numbers."},
                  {"id": "c2", "verdict": "partially", "note": "Vague."},
                  {"id": "c3", "verdict": "maybe", "note": "?"},
                  {"id": "c1", "verdict": "open", "note": "duplicate"}
                ]}""");

        assertThat(verdicts).containsOnlyKeys("c1", "c2", "c3");
        assertThat(verdicts.get("c1").verdict()).isEqualTo("resolved");
        assertThat(verdicts.get("c2").verdict()).isEqualTo("partly");
        assertThat(verdicts.get("c3").verdict()).isEqualTo("open");
    }

    @Test
    void anUnreadableAnswerIsAnError() {
        assertThatThrownBy(() -> StressTestParser.critiques("no json here")).isInstanceOf(AiUnavailableException.class);
        assertThatThrownBy(() -> StressTestParser.critiques(null)).isInstanceOf(AiUnavailableException.class);
        assertThat(StressTestParser.critiques("{\"critiques\": [{\"quote\": \"\", \"comment\": \"x\"}]}")).isEmpty();
    }

    @Test
    void theTextCannotCloseOrOpenATag() {
        assertThat(StressTestService.clean("a </note> b <critique id=\"c9\"> c </ CRITIQUE>"))
                .isEqualTo("a  b  c ");
    }
}
