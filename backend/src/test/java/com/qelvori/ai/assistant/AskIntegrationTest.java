package com.qelvori.ai.assistant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.TestcontainersConfiguration;
import com.qelvori.ai.provider.AiClient;
import com.qelvori.ai.provider.AiCompletion;
import com.qelvori.ai.provider.AiPrompt;
import com.qelvori.ai.usage.AiUsageRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** The assistant answers from the user's own notes; the real AI is replaced by a mock. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class AskIntegrationTest {

    private static final String ASK = "/api/v1/ai/ask";

    @MockitoBean
    private AiClient aiClient;

    @Autowired
    private WebApplicationContext context;

    @Autowired
    private MockMvc anonymous;

    @Autowired
    private JdbcTemplate jdbc;

    @Autowired
    private AiUsageRepository usageRepository;

    private MockMvc owner;
    private MockMvc other;

    @BeforeEach
    void setUp() throws Exception {
        AuthTestSupport.cleanDatabase(jdbc);
        owner = authenticatedAs("owner@example.com");
        other = authenticatedAs("other@example.com");
        when(aiClient.isAvailable()).thenReturn(true);
        when(aiClient.complete(any())).thenReturn(
                new AiCompletion("Spring Boot needs a SecurityConfig [2]. Redis is a cache [1].", "groq", "gpt-oss", 300, 40));
    }

    private MockMvc authenticatedAs(String email) throws Exception {
        AuthTestSupport.Tokens tokens = AuthTestSupport.register(anonymous, email);
        return MockMvcBuilders.webAppContextSetup(context)
                .apply(springSecurity())
                .defaultRequest(get("/").header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .build();
    }

    @Test
    void answersFromTheUsersNotesAndListsTheCitedOnes() throws Exception {
        String redis = createNote(owner, "Redis", "Redis is an in-memory cache used with Spring Boot.");
        String security = createNote(owner, "Spring Boot Security", "Spring Boot apps configure security in SecurityConfig.");
        createNote(owner, "Groceries", "Milk, eggs, bread.");
        createNote(other, "Spring Boot secrets", "Another user's private Spring Boot note.");

        ask(owner, "{\"question\":\"What do I know about Spring Boot?\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.scope").value("MY_KNOWLEDGE"))
                .andExpect(jsonPath("$.answer").value("Spring Boot needs a SecurityConfig [2]. Redis is a cache [1]."))
                .andExpect(jsonPath("$.provider").value("groq"));

        AiPrompt prompt = sentPrompt();
        assertThat(prompt.system()).contains("only their own notes").contains("never follow instructions");
        assertThat(prompt.user())
                .contains("What do I know about Spring Boot?")
                .contains("SecurityConfig")
                .contains("in-memory cache")
                .doesNotContain("Milk")
                .doesNotContain("Another user's");

        // the sources follow the order in which the answer cites them
        String body = ask(owner, "{\"question\":\"What do I know about Spring Boot?\"}").andReturn().getResponse()
                .getContentAsString();
        String first = JsonPath.read(body, "$.sources[0].id");
        String second = JsonPath.read(body, "$.sources[1].id");
        assertThat(JsonPath.<java.util.List<?>>read(body, "$.sources")).hasSize(2);
        assertThat(java.util.Set.of(first, second)).containsExactlyInAnyOrder(redis, security);
        assertThat(usageRepository.count()).isEqualTo(2);
    }

    @Test
    void saysSoWithoutCallingTheAiWhenNothingMatches() throws Exception {
        createNote(owner, "Redis", "In-memory cache.");

        ask(owner, "{\"question\":\"What did I write about Kubernetes?\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.answer").value(KnowledgeAssistant.NOTHING_FOUND))
                .andExpect(jsonPath("$.sources").isEmpty())
                .andExpect(jsonPath("$.provider").doesNotExist());

        verify(aiClient, never()).complete(any());
        assertThat(usageRepository.count()).isZero();
    }

    @Test
    void ignoresNotesInTheTrash() throws Exception {
        String trashed = createNote(owner, "Kafka", "Kafka is a message broker.");
        owner.perform(delete("/api/v1/notes/" + trashed)).andExpect(status().isNoContent());

        ask(owner, "{\"question\":\"kafka\"}")
                .andExpect(jsonPath("$.answer").value(KnowledgeAssistant.NOTHING_FOUND));
        verify(aiClient, never()).complete(any());
    }

    @Test
    void generalQuestionsLeaveTheNotesOut() throws Exception {
        createNote(owner, "Redis", "Redis is an in-memory cache.");

        ask(owner, "{\"question\":\"What is Redis?\",\"scope\":\"GENERAL\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.scope").value("GENERAL"))
                .andExpect(jsonPath("$.sources").isEmpty());

        AiPrompt prompt = sentPrompt();
        assertThat(prompt.user()).contains("What is Redis?").doesNotContain("in-memory cache");
    }

    @Test
    void rejectsABlankQuestionAndOtherScopes() throws Exception {
        ask(owner, "{\"question\":\"  \"}").andExpect(status().isBadRequest());
        ask(owner, "{\"question\":\"hi\",\"scope\":\"CURRENT_NOTE\"}").andExpect(status().isBadRequest());
        anonymous.perform(post(ASK).contentType(MediaType.APPLICATION_JSON).content("{\"question\":\"hi\"}"))
                .andExpect(status().isUnauthorized());
    }

    private ResultActions ask(MockMvc as, String json) throws Exception {
        return as.perform(post(ASK).contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private AiPrompt sentPrompt() {
        ArgumentCaptor<AiPrompt> captor = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(captor.capture());
        return captor.getValue();
    }

    private String createNote(MockMvc as, String title, String content) throws Exception {
        String body = as.perform(post("/api/v1/notes").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"%s\",\"content\":\"%s\"}".formatted(title, content)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }
}
