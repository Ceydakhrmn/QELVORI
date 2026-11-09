package com.qelvori.ai.provider;

import com.qelvori.ai.config.AiProperties;
import com.qelvori.ai.exception.AiUnavailableException;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Sends a prompt to the configured providers in order and returns the first answer. When a provider
 * fails (limit reached, outage, timeout) the next one is tried, so the user does not notice.
 */
public class AiClient {

    private static final Logger log = LoggerFactory.getLogger(AiClient.class);

    private final List<AiProvider> providers;

    public AiClient(List<AiProvider> providers) {
        this.providers = List.copyOf(providers);
    }

    public static AiClient fromProperties(AiProperties properties) {
        List<AiProvider> providers = properties.providers().stream()
                .filter(AiProperties.Provider::isConfigured)
                .<AiProvider>map(provider -> new OpenAiCompatibleProvider(provider, properties.connectTimeout(),
                        properties.timeout()))
                .toList();
        if (providers.isEmpty()) {
            log.warn("No AI provider is configured; AI features will be unavailable. Set GEMINI_API_KEY or GROQ_API_KEY.");
        } else {
            log.info("AI providers in order: {}", providers.stream().map(AiProvider::name).toList());
        }
        return new AiClient(providers);
    }

    public boolean isAvailable() {
        return !providers.isEmpty();
    }

    public AiCompletion complete(AiPrompt prompt) {
        if (providers.isEmpty()) {
            throw new AiUnavailableException("AI is not configured on this server.");
        }
        for (AiProvider provider : providers) {
            try {
                return provider.complete(prompt);
            } catch (AiProviderException e) {
                // only the provider and status are logged, never the user's text
                log.warn("AI provider failed, trying the next one: {}", e.getMessage());
            }
        }
        throw new AiUnavailableException("AI couldn't complete this request. Please try again later.");
    }
}
