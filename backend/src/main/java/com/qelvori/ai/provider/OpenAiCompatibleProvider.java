package com.qelvori.ai.provider;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.qelvori.ai.config.AiProperties;
import java.net.http.HttpClient;
import java.time.Duration;
import java.util.List;
import org.springframework.http.MediaType;
import org.springframework.http.client.BufferingClientHttpRequestFactory;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

/**
 * Talks to any OpenAI-compatible {@code /chat/completions} endpoint. Gemini, Groq, OpenAI and
 * Ollama all offer one, so switching provider is a configuration change only.
 */
public class OpenAiCompatibleProvider implements AiProvider {

    private final String name;
    private final String model;
    private final RestClient restClient;

    /**
     * {@code connectTimeout} is kept short so an unreachable provider is skipped quickly;
     * {@code timeout} covers the whole answer.
     */
    public OpenAiCompatibleProvider(AiProperties.Provider config, Duration connectTimeout, Duration timeout) {
        this.name = config.name();
        this.model = config.model();
        HttpClient httpClient = HttpClient.newBuilder().connectTimeout(connectTimeout).build();
        JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(httpClient);
        requestFactory.setReadTimeout(timeout);
        RestClient.Builder builder = RestClient.builder()
                .baseUrl(stripTrailingSlash(config.baseUrl()))
                // buffered so the request carries a Content-Length instead of being sent chunked
                .requestFactory(new BufferingClientHttpRequestFactory(requestFactory));
        if (config.apiKey() != null && !config.apiKey().isBlank()) {
            builder.defaultHeader("Authorization", "Bearer " + config.apiKey());
        }
        this.restClient = builder.build();
    }

    @Override
    public String name() {
        return name;
    }

    @Override
    public AiCompletion complete(AiPrompt prompt) {
        ChatRequest request = new ChatRequest(
                model,
                List.of(new Message("system", prompt.system()), new Message("user", prompt.user())),
                0.3,
                prompt.maxOutputTokens());
        ChatResponse response;
        try {
            response = restClient.post()
                    .uri("/chat/completions")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(request)
                    .retrieve()
                    .body(ChatResponse.class);
        } catch (RestClientResponseException e) {
            throw new AiProviderException(name + " returned HTTP " + e.getStatusCode().value(), e);
        } catch (ResourceAccessException e) {
            throw new AiProviderException(name + " could not be reached (" + rootCause(e) + ")", e);
        } catch (RestClientException e) {
            throw new AiProviderException(name + " returned an unreadable response", e);
        }
        String content = response == null || response.choices() == null || response.choices().isEmpty()
                || response.choices().getFirst().message() == null
                ? null
                : response.choices().getFirst().message().content();
        if (content == null || content.isBlank()) {
            throw new AiProviderException(name + " returned an empty answer");
        }
        Usage usage = response.usage();
        return new AiCompletion(content.strip(), name, model,
                usage == null ? null : usage.promptTokens(),
                usage == null ? null : usage.completionTokens());
    }

    private static String rootCause(Throwable e) {
        Throwable cause = e;
        while (cause.getCause() != null) {
            cause = cause.getCause();
        }
        return cause.getClass().getSimpleName();
    }

    private static String stripTrailingSlash(String url) {
        return url.endsWith("/") ? url.substring(0, url.length() - 1) : url;
    }

    record ChatRequest(
            String model,
            List<Message> messages,
            double temperature,
            @JsonProperty("max_tokens") int maxTokens) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record Message(String role, String content) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record ChatResponse(List<Choice> choices, Usage usage) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record Choice(Message message) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record Usage(
            @JsonProperty("prompt_tokens") Integer promptTokens,
            @JsonProperty("completion_tokens") Integer completionTokens) {
    }
}
