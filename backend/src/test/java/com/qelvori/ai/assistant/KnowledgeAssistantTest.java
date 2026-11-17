package com.qelvori.ai.assistant;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class KnowledgeAssistantTest {

    @Test
    void keepsTheMeaningfulWordsOfAQuestion() {
        assertThat(KnowledgeAssistant.toAnyWordQuery("What do I know about Spring Boot?"))
                .isEqualTo("Spring:* | Boot:*");
        assertThat(KnowledgeAssistant.toAnyWordQuery("Redis hakkında neler biliyorum?")).isEqualTo("Redis:*");
        assertThat(KnowledgeAssistant.toAnyWordQuery("AI notes")).isEqualTo("AI:*");
    }

    @Test
    void nothingMeaningfulGivesAnEmptyQuery() {
        assertThat(KnowledgeAssistant.toAnyWordQuery("what is it?")).isEmpty();
        assertThat(KnowledgeAssistant.toAnyWordQuery("&|!():*")).isEmpty();
        assertThat(KnowledgeAssistant.toAnyWordQuery(null)).isEmpty();
    }
}
