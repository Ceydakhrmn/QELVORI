package com.qelvori.ai.stresstest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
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
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class StressTestIntegrationTest {

    private static final String CONTENT = "We will reach 10k users in month one.\\nServers cost nothing.";

    private static final String CRITIQUES = """
            ```json
            {"critiques": [
              {"quote": "Servers   cost nothing.", "comment": "They never cost nothing."},
              {"quote": "We will reach 10k users", "comment": "Where do they come from?"},
              {"quote": "Our patent protects us.", "comment": "Not in the note."}
            ]}
            ```""";

    private static final String VERDICTS = """
            {"verdicts": [
              {"id": "c1", "verdict": "resolved", "note": "A real channel."},
              {"id": "c2", "verdict": "resolved", "note": "The model says resolved, but there is no answer."}
            ]}""";

    private static final String JUDGE = """
            {"persona": "tough_investor",
             "critiques": [
               {"id": "c1", "quote": "We will reach 10k users", "comment": "Where do they come from?"},
               {"id": "c2", "quote": "Servers cost nothing.", "comment": "They never cost nothing."}
             ],
             "answers": {"c1": "A partnership with 3 campus cafes, 4k students each.", "c2": "  "}}""";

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
        when(aiClient.complete(any())).thenReturn(new AiCompletion(CRITIQUES, "groq", "test-model", 200, 150));
    }

    @Test
    void anOwnNoteIsCritiquedWithPassagesPlacedOnTheServer() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String id = createNote(tokens, "Coffee app", CONTENT);

        post(tokens.bearer(), "/api/v1/ai/notes/{id}/stress-test", id, "{\"persona\": \"senior_architect\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sourceTitle").value("Coffee app"))
                .andExpect(jsonPath("$.persona").value("senior_architect"))
                .andExpect(jsonPath("$.score").value(0))
                .andExpect(jsonPath("$.critiques.length()").value(2))
                // in the note's order, the invented passage dropped, the place worked out here
                .andExpect(jsonPath("$.critiques[0].id").value("c1"))
                .andExpect(jsonPath("$.critiques[0].quote").value("We will reach 10k users"))
                .andExpect(jsonPath("$.critiques[0].start").value(0))
                .andExpect(jsonPath("$.critiques[0].end").value(23))
                .andExpect(jsonPath("$.critiques[1].quote").value("Servers cost nothing."))
                .andExpect(jsonPath("$.critiques[1].start").value(38))
                .andExpect(jsonPath("$.critiques[1].end").value(59))
                .andExpect(jsonPath("$.critiques[1].comment").value("They never cost nothing."));

        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(prompt.capture());
        assertThat(prompt.getValue().system()).contains("senior software architect", "word for word");
        assertThat(prompt.getValue().user()).contains("<note>", "Servers cost nothing.");
        assertThat(jdbc.queryForObject("SELECT operation FROM ai_usage", String.class)).isEqualTo("STRESS_TEST");
    }

    @Test
    void theJudgesVerdictsSetTheScoreOnTheServer() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String id = createNote(tokens, "Coffee app", CONTENT);
        when(aiClient.complete(any())).thenReturn(new AiCompletion(VERDICTS, "groq", "test-model", 200, 150));

        post(tokens.bearer(), "/api/v1/ai/notes/{id}/stress-test/judge", id, JUDGE)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.verdicts[0].id").value("c1"))
                .andExpect(jsonPath("$.verdicts[0].verdict").value("resolved"))
                .andExpect(jsonPath("$.verdicts[0].note").value("A real channel."))
                // an empty answer stays open whatever the model says
                .andExpect(jsonPath("$.verdicts[1].verdict").value("open"))
                .andExpect(jsonPath("$.score").value(50));

        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(prompt.capture());
        assertThat(prompt.getValue().user()).contains("<critique id=\"c1\">", "3 campus cafes")
                .doesNotContain("<critique id=\"c2\">");
        assertThat(jdbc.queryForObject("SELECT operation FROM ai_usage", String.class)).isEqualTo("STRESS_JUDGE");
    }

    @Test
    void onlyTheUsersOwnNoteAValidPersonaAndAtLeastOneAnswer() throws Exception {
        Tokens owner = AuthTestSupport.register(mockMvc, "owner@example.com");
        Tokens other = AuthTestSupport.register(mockMvc, "other@example.com");
        String theirs = createNote(other, "Theirs", "Their text");
        String mine = createNote(owner, "Mine", CONTENT);
        String noAnswers = JUDGE.replace("A partnership with 3 campus cafes, 4k students each.", "");

        post(owner.bearer(), "/api/v1/ai/notes/{id}/stress-test", theirs, "{\"persona\": \"tough_investor\"}")
                .andExpect(status().isNotFound());
        post(owner.bearer(), "/api/v1/ai/notes/{id}/stress-test", mine, "{\"persona\": \"pirate\"}")
                .andExpect(status().isBadRequest());
        post(owner.bearer(), "/api/v1/ai/notes/{id}/stress-test/judge", mine, noAnswers)
                .andExpect(status().isBadRequest());
        verify(aiClient, never()).complete(any());
    }

    @Test
    void anAnswerWithNoPassageInTheNoteIsAnErrorAndNotCounted() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String id = createNote(tokens, "Plan", CONTENT);
        when(aiClient.complete(any())).thenReturn(new AiCompletion(
                "{\"critiques\": [{\"quote\": \"Invented\", \"comment\": \"x\"}]}", "groq", "m", 1, 1));

        post(tokens.bearer(), "/api/v1/ai/notes/{id}/stress-test", id, "{\"persona\": \"picky_customer\"}")
                .andExpect(status().isServiceUnavailable());
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ai_usage", Integer.class)).isZero();
    }

    @Test
    void aGuestSendsTheTextAndUsesADailyRequest() throws Exception {
        String token = "Bearer " + JsonPath.read(
                mockMvc.perform(MockMvcRequestBuilders.post(
                        "/api/v1/auth/guest")).andReturn().getResponse().getContentAsString(), "$.guestToken");
        String localId = "00000000-0000-0000-0000-000000000009";
        String body = "{\"persona\": \"tough_investor\", \"title\": \"Plan\", \"content\": \"%s\"}"
                .formatted(CONTENT);

        post(token, "/api/v1/ai/notes/{id}/stress-test", localId, body)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.critiques.length()").value(2));
        // a guest's notes are not on the server, so the text is required
        post(token, "/api/v1/ai/notes/{id}/stress-test", localId, "{\"persona\": \"tough_investor\"}")
                .andExpect(status().isBadRequest());
        when(aiClient.complete(any())).thenReturn(new AiCompletion(VERDICTS, "groq", "test-model", 1, 1));
        post(token, "/api/v1/ai/notes/{id}/stress-test/judge", localId, JUDGE)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.score").value(50));
        post(token, "/api/v1/ai/notes/{id}/stress-test/judge", localId, JUDGE).andExpect(status().isOk());
        post(token, "/api/v1/ai/notes/{id}/stress-test/judge", localId, JUDGE)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("GUEST_AI_LIMIT_EXCEEDED"));
    }

    @Test
    void theAiLimitsApply() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String id = createNote(tokens, "Plan", CONTENT);
        for (int i = 0; i < 10; i++) {
            post(tokens.bearer(), "/api/v1/ai/notes/{id}/stress-test", id, "{\"persona\": \"tough_investor\"}")
                    .andExpect(status().isOk());
        }

        post(tokens.bearer(), "/api/v1/ai/notes/{id}/stress-test", id, "{\"persona\": \"tough_investor\"}")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.limit").value("per_minute"));
    }

    private String createNote(Tokens tokens, String title, String content) throws Exception {
        String body = mockMvc.perform(MockMvcRequestBuilders
                        .post("/api/v1/notes")
                        .header(HttpHeaders.AUTHORIZATION, tokens.bearer())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"%s\",\"content\":\"%s\"}".formatted(title, content)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    private ResultActions post(String bearer, String path, String noteId, String json) throws Exception {
        return mockMvc.perform(MockMvcRequestBuilders.post(path, noteId)
                .header(HttpHeaders.AUTHORIZATION, bearer)
                .contentType(MediaType.APPLICATION_JSON)
                .content(json));
    }
}
