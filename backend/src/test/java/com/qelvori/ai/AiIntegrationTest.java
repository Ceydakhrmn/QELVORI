package com.qelvori.ai;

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
import com.qelvori.ai.exception.AiUnavailableException;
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

/** The real AI is replaced by a mock: these tests never call an external service. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class AiIntegrationTest {

    private static final String EXECUTE = "/api/v1/ai/execute";
    private static final String NOTES = "/api/v1/notes";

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

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() throws Exception {
        AuthTestSupport.cleanDatabase(jdbc);
        mockMvc = authenticatedAs("owner@example.com");
        when(aiClient.isAvailable()).thenReturn(true);
        when(aiClient.complete(any())).thenReturn(new AiCompletion("AI answer", "gemini", "gemini-flash", 120, 30));
    }

    private MockMvc authenticatedAs(String email) throws Exception {
        AuthTestSupport.Tokens tokens = AuthTestSupport.register(anonymous, email);
        return MockMvcBuilders.webAppContextSetup(context)
                .apply(springSecurity())
                .defaultRequest(get("/").header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .build();
    }

    @Test
    void summarizesSelectedText() throws Exception {
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"SUMMARIZE\",\"selectedText\":\"Redis is fast.\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content").value("AI answer"))
                .andExpect(jsonPath("$.scope").value("SELECTED_TEXT"))
                .andExpect(jsonPath("$.operation").value("SUMMARIZE"))
                .andExpect(jsonPath("$.provider").value("gemini"))
                .andExpect(jsonPath("$.model").value("gemini-flash"));

        AiPrompt prompt = sentPrompt();
        assertThat(prompt.user()).contains("<text>\nRedis is fast.\n</text>").startsWith("Task: Summarize");
        assertThat(usageRepository.count()).isEqualTo(1);
    }

    @Test
    void worksOnTheWholeNoteWithoutChangingIt() throws Exception {
        String noteId = createNote("Spring Security", "JWT ile kimlik doğrulama.");

        execute("{\"scope\":\"CURRENT_NOTE\",\"operation\":\"BULLET_POINTS\",\"noteId\":\"%s\"}".formatted(noteId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content").value("AI answer"));

        AiPrompt prompt = sentPrompt();
        assertThat(prompt.user()).contains("Note title: Spring Security").contains("JWT ile kimlik doğrulama.");
        // the AI never edits the note itself
        mockMvc.perform(get(NOTES + "/" + noteId))
                .andExpect(jsonPath("$.content").value("JWT ile kimlik doğrulama."));
    }

    @Test
    void askSendsTheQuestion() throws Exception {
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"ASK\",\"selectedText\":\"JWT tokens\","
                + "\"question\":\"Why JWT?\",\"instruction\":\"answer briefly\"}")
                .andExpect(status().isOk());

        assertThat(sentPrompt().user()).contains("Question: Why JWT?").contains("answer briefly");
    }

    @Test
    void validatesTheRequest() throws Exception {
        execute("{\"operation\":\"SUMMARIZE\",\"selectedText\":\"x\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.scope").value("scope is required"));
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"NOT_A_THING\",\"selectedText\":\"x\"}")
                .andExpect(status().isBadRequest());
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"SUMMARIZE\",\"selectedText\":\"  \"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("selectedText is required for SELECTED_TEXT."));
        execute("{\"scope\":\"CURRENT_NOTE\",\"operation\":\"SUMMARIZE\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("noteId is required for CURRENT_NOTE."));
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"ASK\",\"selectedText\":\"x\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("question is required for ASK."));
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"SUMMARIZE\",\"selectedText\":\"%s\"}"
                .formatted("a".repeat(20001)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("The text is too long for AI (at most 20000 characters)."));

        String empty = createNote("Empty", "");
        execute("{\"scope\":\"CURRENT_NOTE\",\"operation\":\"SUMMARIZE\",\"noteId\":\"%s\"}".formatted(empty))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("The note is empty."));

        verify(aiClient, never()).complete(any());
        assertThat(usageRepository.count()).isZero();
    }

    @Test
    void cannotUseOtherUsersOrTrashedNotes() throws Exception {
        String trashed = createNote("Old", "content");
        mockMvc.perform(delete(NOTES + "/" + trashed));
        execute("{\"scope\":\"CURRENT_NOTE\",\"operation\":\"SUMMARIZE\",\"noteId\":\"%s\"}".formatted(trashed))
                .andExpect(status().isNotFound());

        String mine = createNote("Private", "secret content");
        MockMvc other = authenticatedAs("other@example.com");
        other.perform(post(EXECUTE).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"scope\":\"CURRENT_NOTE\",\"operation\":\"SUMMARIZE\",\"noteId\":\"%s\"}"
                                .formatted(mine)))
                .andExpect(status().isNotFound());

        verify(aiClient, never()).complete(any());
    }

    @Test
    void reportsWhenAiIsUnavailableAndDoesNotCountIt() throws Exception {
        when(aiClient.complete(any()))
                .thenThrow(new AiUnavailableException("AI couldn't complete this request. Please try again later."));

        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"SUMMARIZE\",\"selectedText\":\"x\"}")
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.detail").value("AI couldn't complete this request. Please try again later."));

        assertThat(usageRepository.count()).isZero();
    }

    @Test
    void limitsRequestsPerMinute() throws Exception {
        String body = "{\"scope\":\"SELECTED_TEXT\",\"operation\":\"SHORT_SUMMARY\",\"selectedText\":\"x\"}";
        for (int i = 0; i < 10; i++) {
            execute(body).andExpect(status().isOk());
        }

        execute(body)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.detail").value("Too many AI requests. Please wait a minute and try again."))
                .andExpect(jsonPath("$.limit").value("per_minute"));

        // limits are per user
        authenticatedAs("other@example.com")
                .perform(post(EXECUTE).contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk());
    }

    @Test
    void usageShowsTodaysCount() throws Exception {
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"EXPLAIN\",\"selectedText\":\"x\"}");
        execute("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"EXPLAIN\",\"selectedText\":\"y\"}");

        mockMvc.perform(get("/api/v1/ai/usage"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.available").value(true))
                .andExpect(jsonPath("$.usedToday").value(2))
                .andExpect(jsonPath("$.dailyLimit").value(50))
                .andExpect(jsonPath("$.remainingToday").value(48));
    }

    @Test
    void requiresAuthentication() throws Exception {
        anonymous.perform(post(EXECUTE).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"scope\":\"SELECTED_TEXT\",\"operation\":\"SUMMARIZE\",\"selectedText\":\"x\"}"))
                .andExpect(status().isUnauthorized());
    }

    private ResultActions execute(String json) throws Exception {
        return mockMvc.perform(post(EXECUTE).contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private AiPrompt sentPrompt() {
        ArgumentCaptor<AiPrompt> captor = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(captor.capture());
        return captor.getValue();
    }

    private String createNote(String title, String content) throws Exception {
        String body = mockMvc.perform(post(NOTES).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"%s\",\"content\":\"%s\"}".formatted(title, content)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }
}
