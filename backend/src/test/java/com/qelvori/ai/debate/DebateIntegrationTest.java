package com.qelvori.ai.debate;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.AuthTestSupport.Tokens;
import com.qelvori.TestcontainersConfiguration;
import com.qelvori.ai.provider.AiClient;
import com.qelvori.ai.provider.AiCompletion;
import com.qelvori.ai.provider.AiPrompt;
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

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class DebateIntegrationTest {

    private static final String DEBATE = "/api/v1/ai/notes/debate";
    private static final String ANSWER = """
            ```json
            {"core_conflict": "Raw speed against operational simplicity.",
             "rounds": [{"round_title": "Opening Thesis", "speaker": "A", "argument": "Memory is fast",
                         "weakness_exposed": "B never measures peak load"},
                        {"round_title": "Counter-Attack", "speaker": "B", "argument": "One less service to run",
                         "weakness_exposed": "A adds a service before there is a problem"}],
             "vori_verdict": "Start simple, add Redis when it hurts.",
             "suggested_questions": ["What if traffic doubles?", "What if the team is one person?",
                                     "What if memory costs twice as much?"],
             "synthesized_markdown": "# Caching plan\\n\\nStart with Postgres."}
            ```""";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbc;

    @MockitoBean
    private AiClient aiClient;

    @BeforeEach
    void setUp() {
        AuthTestSupport.cleanDatabase(jdbc);
        when(aiClient.isAvailable()).thenReturn(true);
        when(aiClient.complete(any())).thenReturn(new AiCompletion(ANSWER, "groq", "test-model", 300, 200));
    }

    @Test
    void twoOwnNotesDebateAndTheRequestIsCounted() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String a = createNote(tokens, "Redis", "Redis keeps data in memory, so reads are fast.");
        String b = createNote(tokens, "Postgres", "Postgres can cache too; fewer services is better.");

        debate(tokens.bearer(), "{\"noteAId\":\"%s\",\"noteBId\":\"%s\"}".formatted(a, b))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.noteATitle").value("Redis"))
                .andExpect(jsonPath("$.noteBTitle").value("Postgres"))
                .andExpect(jsonPath("$.coreConflict").value("Raw speed against operational simplicity."))
                .andExpect(jsonPath("$.rounds.length()").value(2))
                .andExpect(jsonPath("$.rounds[0].roundTitle").value("Opening Thesis"))
                .andExpect(jsonPath("$.rounds[1].speaker").value("B"))
                .andExpect(jsonPath("$.rounds[1].weaknessExposed").value("A adds a service before there is a problem"))
                .andExpect(jsonPath("$.voriVerdict").value("Start simple, add Redis when it hurts."))
                .andExpect(jsonPath("$.suggestedQuestions.length()").value(3))
                .andExpect(jsonPath("$.synthesizedMarkdown").value("# Caching plan\n\nStart with Postgres."));

        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(prompt.capture());
        assertThat(prompt.getValue().user())
                .contains("<note_a>\n# Redis", "reads are fast", "<note_b>\n# Postgres", "fewer services");
        assertThat(prompt.getValue().system()).contains("Opening Thesis", "Blind Spots & Risks", "Final Defense");
        // a deep debate needs room to finish its JSON
        assertThat(prompt.getValue().maxOutputTokens()).isGreaterThanOrEqualTo(DebateService.DEBATE_OUTPUT_TOKENS);
        assertThat(jdbc.queryForObject("SELECT operation FROM ai_usage", String.class)).isEqualTo("DEBATE");
    }

    @Test
    void onlyTheUsersOwnTwoDifferentNotes() throws Exception {
        Tokens owner = AuthTestSupport.register(mockMvc, "owner@example.com");
        Tokens other = AuthTestSupport.register(mockMvc, "other@example.com");
        String mine = createNote(owner, "Mine", "My text");
        String theirs = createNote(other, "Theirs", "Their text");

        debate(owner.bearer(), "{\"noteAId\":\"%s\",\"noteBId\":\"%s\"}".formatted(mine, theirs))
                .andExpect(status().isNotFound());
        debate(owner.bearer(), "{\"noteAId\":\"%s\",\"noteBId\":\"%s\"}".formatted(mine, mine))
                .andExpect(status().isBadRequest());
        debate(owner.bearer(), "{\"noteAId\":\"%s\"}".formatted(mine)).andExpect(status().isBadRequest());
        verify(aiClient, never()).complete(any());
    }

    @Test
    void aSignedInUserCanSendTheNotesTextInsteadOfIds() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");

        debate(tokens.bearer(), """
                {"noteA": {"title": "Redis", "content": "Fast in memory"},
                 "noteB": {"title": "", "content": "Fewer services"}}""")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.noteATitle").value("Redis"))
                .andExpect(jsonPath("$.noteBTitle").value("Untitled"))
                .andExpect(jsonPath("$.voriVerdict").value("Start simple, add Redis when it hurts."));

        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(prompt.capture());
        assertThat(prompt.getValue().user()).contains("<note_a>\n# Redis", "Fast in memory", "Fewer services");
        assertThat(jdbc.queryForObject("SELECT operation FROM ai_usage", String.class)).isEqualTo("DEBATE");
    }

    @Test
    void oneSavedNoteCanDebateASentText() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String saved = createNote(tokens, "Postgres", "Postgres can cache too");

        debate(tokens.bearer(), """
                {"noteA": {"title": "Redis", "content": "Fast in memory"}, "noteBId": "%s"}""".formatted(saved))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.noteATitle").value("Redis"))
                .andExpect(jsonPath("$.noteBTitle").value("Postgres"));
        // an id wins over a text sent for the same side
        debate(tokens.bearer(), """
                {"noteAId": "%s", "noteA": {"title": "Ignored", "content": "x"},
                 "noteB": {"title": "Redis", "content": "Fast"}}""".formatted(saved))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.noteATitle").value("Postgres"));
        // a side with neither, or with blank text, is a bad request
        debate(tokens.bearer(), """
                {"noteA": {"title": "Redis", "content": "Fast"}}""").andExpect(status().isBadRequest());
        debate(tokens.bearer(), """
                {"noteA": {"title": "Redis", "content": " "}, "noteBId": "%s"}""".formatted(saved))
                .andExpect(status().isBadRequest());
    }

    @Test
    void anUnreadableAnswerIsAnErrorAndNotCounted() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String a = createNote(tokens, "A", "One view");
        String b = createNote(tokens, "B", "Another view");
        when(aiClient.complete(any())).thenReturn(new AiCompletion("I'd rather not.", "groq", "m", 1, 1));

        debate(tokens.bearer(), "{\"noteAId\":\"%s\",\"noteBId\":\"%s\"}".formatted(a, b))
                .andExpect(status().isServiceUnavailable());
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ai_usage", Integer.class)).isZero();
    }

    @Test
    void aGuestSendsTheTextAndUsesADailyRequest() throws Exception {
        String token = "Bearer " + JsonPath.read(
                mockMvc.perform(post("/api/v1/auth/guest")).andReturn().getResponse().getContentAsString(),
                "$.guestToken");
        String body = """
                {"noteA": {"title": "Redis", "content": "Fast in memory"},
                 "noteB": {"title": "Postgres", "content": "Simpler setup"}}""";

        debate(token, body).andExpect(status().isOk()).andExpect(jsonPath("$.noteATitle").value("Redis"));
        // a guest cannot point at notes on the server
        debate(token, "{\"noteAId\":\"00000000-0000-0000-0000-000000000001\","
                + "\"noteBId\":\"00000000-0000-0000-0000-000000000002\"}").andExpect(status().isBadRequest());
        debate(token, body).andExpect(status().isOk());
        debate(token, body).andExpect(status().isOk());
        debate(token, body)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("GUEST_AI_LIMIT_EXCEEDED"));
    }

    @Test
    void aGuestsUnreadableAnswerGivesTheRequestBack() throws Exception {
        String token = "Bearer " + JsonPath.read(
                mockMvc.perform(post("/api/v1/auth/guest")).andReturn().getResponse().getContentAsString(),
                "$.guestToken");
        when(aiClient.complete(any())).thenReturn(new AiCompletion("nope", "groq", "m", 1, 1));

        debate(token, """
                {"noteA": {"title": "A", "content": "x"}, "noteB": {"title": "B", "content": "y"}}""")
                .andExpect(status().isServiceUnavailable());
        assertThat(jdbc.queryForObject("SELECT daily_ai_count FROM guest_sessions", Integer.class)).isZero();
    }

    private String createNote(Tokens tokens, String title, String content) throws Exception {
        String body = mockMvc.perform(post("/api/v1/notes")
                        .header(HttpHeaders.AUTHORIZATION, tokens.bearer())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"%s\",\"content\":\"%s\"}".formatted(title, content)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    private ResultActions debate(String bearer, String json) throws Exception {
        return mockMvc.perform(post(DEBATE)
                .header(HttpHeaders.AUTHORIZATION, bearer)
                .contentType(MediaType.APPLICATION_JSON)
                .content(json));
    }
}
