package com.qelvori.ai.config;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import java.time.Duration;
import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.ConstructorBinding;
import org.springframework.validation.annotation.Validated;

/**
 * AI settings. Providers are tried in order; one without an API key is skipped, so the app runs
 * (with AI reported as unavailable) even when no key is configured.
 */
@Validated
@ConfigurationProperties(prefix = "app.ai")
public record AiProperties(
        @Valid List<Provider> providers,
        @Min(1) int dailyLimitPerUser,
        @Min(1) int perMinuteLimitPerUser,
        @Min(100) int maxInputChars,
        @Min(64) int maxOutputTokens,
        @NotNull Duration connectTimeout,
        @NotNull Duration timeout) {

    public AiProperties {
        providers = providers == null ? List.of() : List.copyOf(providers);
    }

    /** Any service with an OpenAI-compatible chat completions API (Gemini, Groq, OpenAI, Ollama ...). */
    public record Provider(String name, String baseUrl, String apiKey, String model, String visionModel) {

        @ConstructorBinding
        public Provider {
        }

        public Provider(String name, String baseUrl, String apiKey, String model) {
            this(name, baseUrl, apiKey, model, null);
        }

        /** The model that reads images; the main model when none is set (Gemini reads images itself). */
        public String visionModelOrDefault() {
            return notBlank(visionModel) ? visionModel : model;
        }

        public boolean isConfigured() {
            return notBlank(name) && notBlank(baseUrl) && notBlank(model)
                    && (notBlank(apiKey) || isLocal());
        }

        // a local server such as Ollama needs no key
        private boolean isLocal() {
            return baseUrl.startsWith("http://localhost") || baseUrl.startsWith("http://127.0.0.1");
        }

        private static boolean notBlank(String value) {
            return value != null && !value.isBlank();
        }
    }
}
