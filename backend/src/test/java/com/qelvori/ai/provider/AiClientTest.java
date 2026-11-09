package com.qelvori.ai.provider;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.config.AiProperties;
import com.qelvori.ai.exception.AiUnavailableException;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

class AiClientTest {

    private static final AiPrompt PROMPT = new AiPrompt("s", "u", 64);

    private final List<String> calls = new ArrayList<>();

    private AiProvider failing(String name) {
        return new AiProvider() {
            public String name() {
                return name;
            }

            public AiCompletion complete(AiPrompt prompt) {
                calls.add(name);
                throw new AiProviderException(name + " returned HTTP 429");
            }
        };
    }

    private AiProvider working(String name) {
        return new AiProvider() {
            public String name() {
                return name;
            }

            public AiCompletion complete(AiPrompt prompt) {
                calls.add(name);
                return new AiCompletion("answer from " + name, name, "m", 1, 1);
            }
        };
    }

    @Test
    void usesTheFirstProviderWhenItWorks() {
        AiClient client = new AiClient(List.of(working("gemini"), working("groq")));

        assertThat(client.complete(PROMPT).provider()).isEqualTo("gemini");
        assertThat(calls).containsExactly("gemini");
    }

    @Test
    void fallsBackToTheNextProvider() {
        AiClient client = new AiClient(List.of(failing("gemini"), working("groq")));

        assertThat(client.complete(PROMPT).content()).isEqualTo("answer from groq");
        assertThat(calls).containsExactly("gemini", "groq");
    }

    @Test
    void failsWhenEveryProviderFails() {
        AiClient client = new AiClient(List.of(failing("gemini"), failing("groq")));

        assertThatThrownBy(() -> client.complete(PROMPT))
                .isInstanceOf(AiUnavailableException.class)
                .hasMessage("AI couldn't complete this request. Please try again later.");
    }

    @Test
    void providersWithoutAKeyAreSkipped() {
        AiProperties properties = new AiProperties(List.of(
                new AiProperties.Provider("gemini", "https://example.com/v1", "", "m"),
                new AiProperties.Provider("groq", "https://example.com/v1", null, "m")),
                50, 10, 20000, 2048, Duration.ofSeconds(1), Duration.ofSeconds(5));

        AiClient client = AiClient.fromProperties(properties);

        assertThat(client.isAvailable()).isFalse();
        assertThatThrownBy(() -> client.complete(PROMPT))
                .isInstanceOf(AiUnavailableException.class)
                .hasMessage("AI is not configured on this server.");
    }

    @Test
    void aLocalServerNeedsNoKey() {
        assertThat(new AiProperties.Provider("ollama", "http://localhost:11434/v1", null, "qwen2.5:3b")
                .isConfigured()).isTrue();
    }
}
