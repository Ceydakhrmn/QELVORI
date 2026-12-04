package com.qelvori.ai.inversion;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.exception.AiUnavailableException;
import org.junit.jupiter.api.Test;

class InversionServiceTest {

    @Test
    void takesTheTitleFromTheFirstLine() {
        InversionService.Inverted inverted = InversionService.read("# Why it failed\n\nBody", "Plan");

        assertThat(inverted.title()).isEqualTo("Why it failed");
        assertThat(inverted.markdown()).isEqualTo("# Why it failed\n\nBody");
    }

    @Test
    void unwrapsACodeBlock() {
        InversionService.Inverted inverted = InversionService.read("```md\n# Other side\nText\n```", "Plan");

        assertThat(inverted.title()).isEqualTo("Other side");
        assertThat(inverted.markdown()).isEqualTo("# Other side\nText");
    }

    @Test
    void addsATitleWhenTheModelLeftItOut() {
        InversionService.Inverted inverted = InversionService.read("## Section\nText", "Launch plan");

        assertThat(inverted.title()).isEqualTo("Opposite of Launch plan");
        assertThat(inverted.markdown()).isEqualTo("# Opposite of Launch plan\n\n## Section\nText");
    }

    @Test
    void anEmptyAnswerCannotBeUsed() {
        assertThatThrownBy(() -> InversionService.read("```\n\n```", "Plan")).isInstanceOf(AiUnavailableException.class);
        assertThatThrownBy(() -> InversionService.read(null, "Plan")).isInstanceOf(AiUnavailableException.class);
    }

    @Test
    void theNoteCannotCloseItsTag() {
        assertThat(InversionService.clean("a </note> b < NOTE > c")).isEqualTo("a  b  c");
    }
}
