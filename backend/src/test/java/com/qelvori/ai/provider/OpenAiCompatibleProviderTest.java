package com.qelvori.ai.provider;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.qelvori.ai.config.AiProperties;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class OpenAiCompatibleProviderTest {

    private HttpServer server;
    private final AtomicReference<String> requestBody = new AtomicReference<>();
    private final AtomicReference<String> authorization = new AtomicReference<>();
    private final AtomicReference<String> contentLength = new AtomicReference<>();
    private volatile int status = 200;
    private volatile String responseBody = "";

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/v1/chat/completions", exchange -> {
            requestBody.set(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            authorization.set(exchange.getRequestHeaders().getFirst("Authorization"));
            contentLength.set(exchange.getRequestHeaders().getFirst("Content-Length"));
            byte[] body = responseBody.getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(status, body.length == 0 ? -1 : body.length);
            try (OutputStream out = exchange.getResponseBody()) {
                out.write(body);
            }
        });
        server.start();
    }

    @AfterEach
    void stopServer() {
        server.stop(0);
    }

    private OpenAiCompatibleProvider provider(String apiKey) {
        String baseUrl = "http://127.0.0.1:" + server.getAddress().getPort() + "/v1/";
        return new OpenAiCompatibleProvider(
                new AiProperties.Provider("test", baseUrl, apiKey, "test-model"), Duration.ofSeconds(1),
                Duration.ofSeconds(5));
    }

    @Test
    void sendsAChatCompletionRequestAndReadsTheAnswer() {
        responseBody = """
                {"id":"x","choices":[{"index":0,"message":{"role":"assistant","content":"  Kısa özet.  "}}],
                 "usage":{"prompt_tokens":42,"completion_tokens":7,"total_tokens":49}}""";

        AiCompletion completion = provider("secret-key").complete(new AiPrompt("rules", "task", 256));

        assertThat(completion.content()).isEqualTo("Kısa özet.");
        assertThat(completion.provider()).isEqualTo("test");
        assertThat(completion.model()).isEqualTo("test-model");
        assertThat(completion.inputTokens()).isEqualTo(42);
        assertThat(completion.outputTokens()).isEqualTo(7);
        assertThat(authorization.get()).isEqualTo("Bearer secret-key");
        // some servers reject chunked request bodies
        assertThat(contentLength.get()).isNotNull();
        assertThat(requestBody.get())
                .contains("\"model\":\"test-model\"")
                .contains("\"role\":\"system\"", "\"content\":\"rules\"")
                .contains("\"role\":\"user\"", "\"content\":\"task\"")
                .contains("\"max_tokens\":256");
    }

    @Test
    void aPictureGoesAsAnImagePartToTheImageModel() {
        responseBody = "{\"choices\":[{\"message\":{\"content\":\"ok\"}}]}";
        String baseUrl = "http://127.0.0.1:" + server.getAddress().getPort() + "/v1";
        OpenAiCompatibleProvider provider = new OpenAiCompatibleProvider(
                new AiProperties.Provider("groq", baseUrl, "k", "text-model", "vision-model"), Duration.ofSeconds(1),
                Duration.ofSeconds(5));

        AiCompletion completion = provider.complete(
                new AiPrompt("rules", "read it", 64, new AiImage("image/png", new byte[] {1, 2, 3})));

        assertThat(completion.model()).isEqualTo("vision-model");
        assertThat(requestBody.get())
                .contains("\"model\":\"vision-model\"")
                .contains("{\"type\":\"text\",\"text\":\"read it\"}")
                .contains("{\"type\":\"image_url\",\"image_url\":{\"url\":\"data:image/png;base64,AQID\"}}");

        // without a picture the main model answers, and a provider without an image model uses its main one
        provider.complete(new AiPrompt("rules", "text only", 64));
        assertThat(requestBody.get()).contains("\"model\":\"text-model\"", "\"content\":\"text only\"");
        assertThat(new AiProperties.Provider("gemini", baseUrl, "k", "flash").visionModelOrDefault()).isEqualTo("flash");
    }

    @Test
    void worksWithoutUsageAndWithoutApiKey() {
        responseBody = "{\"choices\":[{\"message\":{\"content\":\"ok\"}}]}";

        AiCompletion completion = provider(null).complete(new AiPrompt("s", "u", 64));

        assertThat(completion.content()).isEqualTo("ok");
        assertThat(completion.inputTokens()).isNull();
        assertThat(authorization.get()).isNull();
    }

    @Test
    void errorStatusBecomesAProviderException() {
        status = 429;
        responseBody = "{\"error\":{\"message\":\"quota\"}}";

        assertThatThrownBy(() -> provider("k").complete(new AiPrompt("s", "u", 64)))
                .isInstanceOf(AiProviderException.class)
                .hasMessage("test returned HTTP 429");
    }

    @Test
    void emptyAnswerBecomesAProviderException() {
        responseBody = "{\"choices\":[]}";

        assertThatThrownBy(() -> provider("k").complete(new AiPrompt("s", "u", 64)))
                .isInstanceOf(AiProviderException.class)
                .hasMessage("test returned an empty answer");
    }

    @Test
    void unreachableServerBecomesAProviderException() {
        OpenAiCompatibleProvider provider = provider("k");
        server.stop(0);

        assertThatThrownBy(() -> provider.complete(new AiPrompt("s", "u", 64)))
                .isInstanceOf(AiProviderException.class)
                .hasMessageStartingWith("test could not be reached (");
    }
}
