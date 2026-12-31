package com.qelvori.ai.config;

import static org.assertj.core.api.Assertions.assertThat;

import com.qelvori.ai.provider.AiCompletion;
import com.qelvori.ai.provider.AiImage;
import com.qelvori.ai.provider.AiPrompt;
import com.qelvori.ai.provider.OpenAiCompatibleProvider;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.context.properties.bind.Binder;
import org.springframework.core.env.MapPropertySource;
import org.springframework.core.env.PropertiesPropertySource;
import org.springframework.core.env.StandardEnvironment;
import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.support.PropertiesLoaderUtils;

/** The AI models the backend uses when .env sets none, read from the real application.properties. */
class AiDefaultModelsTest {

    private HttpServer server;
    private final List<String> requests = new CopyOnWriteArrayList<>();

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/v1/chat/completions", exchange -> {
            requests.add(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            byte[] body = "{\"choices\":[{\"message\":{\"content\":\"ok\"}}]}".getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(200, body.length);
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

    /** application.properties alone, as on a machine whose .env sets no model, plus [overrides]. */
    private static AiProperties settings(Map<String, Object> overrides) throws IOException {
        StandardEnvironment environment = new StandardEnvironment();
        // the machine's own variables (a developer's GROQ_VISION_MODEL, say) must not change the result
        environment.getPropertySources().remove(StandardEnvironment.SYSTEM_ENVIRONMENT_PROPERTY_SOURCE_NAME);
        environment.getPropertySources().remove(StandardEnvironment.SYSTEM_PROPERTIES_PROPERTY_SOURCE_NAME);
        environment.getPropertySources().addFirst(new PropertiesPropertySource("application",
                PropertiesLoaderUtils.loadProperties(new ClassPathResource("application.properties"))));
        environment.getPropertySources().addFirst(new MapPropertySource("env", overrides));
        return Binder.get(environment).bind("app.ai", AiProperties.class).get();
    }

    private AiProperties.Provider provider(AiProperties settings, String name) {
        return settings.providers().stream().filter(p -> p.name().equals(name)).findFirst().orElseThrow();
    }

    @Test
    void picturesGoToLightImageModelsWhileTextKeepsTheMainModels() throws IOException {
        AiProperties settings = settings(Map.of());

        AiProperties.Provider gemini = provider(settings, "gemini");
        assertThat(gemini.model()).isEqualTo("gemini-flash-latest");
        assertThat(gemini.visionModelOrDefault()).isEqualTo("gemini-flash-lite-latest");

        AiProperties.Provider groq = provider(settings, "groq");
        assertThat(groq.model()).isEqualTo("openai/gpt-oss-120b");
        // Llama 4 Scout was retired by Groq; Qwen is the model in its list that reads pictures
        assertThat(groq.visionModelOrDefault()).isEqualTo("qwen/qwen3.8-27b");
        assertThat(settings.providers()).extracting(AiProperties.Provider::name).containsExactly("gemini", "groq");
    }

    @Test
    void envSettingsStillChooseTheImageModels() throws IOException {
        AiProperties settings = settings(Map.of("GEMINI_VISION_MODEL", "gemini-x", "GROQ_VISION_MODEL", "groq-y",
                "GEMINI_MODEL", "gemini-main"));

        assertThat(provider(settings, "gemini").model()).isEqualTo("gemini-main");
        assertThat(provider(settings, "gemini").visionModelOrDefault()).isEqualTo("gemini-x");
        assertThat(provider(settings, "groq").visionModelOrDefault()).isEqualTo("groq-y");
    }

    @Test
    void aJobPostingPictureIsSentToTheImageModelAndTextToTheMainModel() throws IOException {
        String baseUrl = "http://127.0.0.1:" + server.getAddress().getPort() + "/v1";
        for (String name : List.of("gemini", "groq")) {
            AiProperties.Provider configured = provider(settings(Map.of()), name);
            OpenAiCompatibleProvider provider = new OpenAiCompatibleProvider(
                    new AiProperties.Provider(name, baseUrl, "k", configured.model(), configured.visionModel()),
                    Duration.ofSeconds(1), Duration.ofSeconds(5));
            requests.clear();

            AiCompletion picture = provider.complete(new AiPrompt("rules", "read the posting", 64,
                    new AiImage("image/png", new byte[] {1, 2, 3})));
            AiCompletion text = provider.complete(new AiPrompt("rules", "summarize", 64));

            assertThat(picture.model()).isEqualTo(configured.visionModelOrDefault());
            assertThat(requests.get(0)).contains("\"model\":\"" + configured.visionModelOrDefault() + "\"");
            assertThat(text.model()).isEqualTo(configured.model());
            assertThat(requests.get(1)).contains("\"model\":\"" + configured.model() + "\"");
        }
    }
}
