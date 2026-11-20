package com.qelvori.guest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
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
import java.time.Duration;
import java.time.Instant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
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
class GuestIntegrationTest {

    private static final String GUEST = "/api/v1/auth/guest";
    private static final String SELECTED_TEXT = """
            {"scope":"SELECTED_TEXT","operation":"SUMMARIZE","selectedText":"Redis is an in-memory store."}""";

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
        when(aiClient.complete(any())).thenReturn(new AiCompletion("AI answer", "gemini", "gemini-flash", 10, 5));
    }

    @Test
    void startsASevenDayGuestWithAQuotaOfThreeAiRequests() throws Exception {
        String body = startGuest("10.0.0.1")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.guestId").isNotEmpty())
                .andExpect(jsonPath("$.guestToken").isNotEmpty())
                .andExpect(jsonPath("$.aiDailyLimit").value(3))
                .andExpect(jsonPath("$.aiUsedToday").value(0))
                .andReturn().getResponse().getContentAsString();

        Instant created = Instant.parse(JsonPath.read(body, "$.createdAt"));
        Instant expires = Instant.parse(JsonPath.read(body, "$.expiresAt"));
        assertThat(Duration.between(created, expires)).isEqualTo(Duration.ofDays(7));
        // the IP address itself is never stored
        String ipHash = jdbc.queryForObject("SELECT ip_hash FROM guest_sessions", String.class);
        assertThat(ipHash).hasSize(64).doesNotContain("10.0.0.1");
    }

    @Test
    void aGuestTokenOpensTheAiEndpointsOnly() throws Exception {
        String token = guestToken("10.0.0.1");

        mockMvc.perform(get("/api/v1/notes").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/v1/folders").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/v1/auth/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/v1/ai/usage").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.usedToday").value(0))
                .andExpect(jsonPath("$.dailyLimit").value(3));
    }

    @Test
    void threeAiRequestsADayThenGuestAiLimitExceeded() throws Exception {
        String token = guestToken("10.0.0.1");

        for (int i = 0; i < 3; i++) {
            execute(token, SELECTED_TEXT).andExpect(status().isOk()).andExpect(jsonPath("$.content").value("AI answer"));
        }
        execute(token, SELECTED_TEXT)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("GUEST_AI_LIMIT_EXCEEDED"));
        mockMvc.perform(get("/api/v1/ai/usage").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(jsonPath("$.usedToday").value(3))
                .andExpect(jsonPath("$.remainingToday").value(0));
    }

    @Test
    void aFailedAiCallDoesNotCostARequest() throws Exception {
        String token = guestToken("10.0.0.1");
        when(aiClient.complete(any())).thenThrow(new AiUnavailableException("AI is down"));

        execute(token, SELECTED_TEXT).andExpect(status().isServiceUnavailable());

        mockMvc.perform(get("/api/v1/ai/usage").header(HttpHeaders.AUTHORIZATION, "Bearer " + token))
                .andExpect(jsonPath("$.usedToday").value(0));
    }

    @Test
    void aGuestSendsTheTextItselfAndAsksOnlyInGeneral() throws Exception {
        String token = guestToken("10.0.0.1");

        execute(token, """
                {"scope":"CURRENT_NOTE","operation":"SUMMARIZE","noteId":"00000000-0000-0000-0000-000000000001"}""")
                .andExpect(status().isBadRequest());
        ask(token, "MY_KNOWLEDGE").andExpect(status().isBadRequest());
        ask(token, "GENERAL").andExpect(status().isOk()).andExpect(jsonPath("$.answer").value("AI answer"));
    }

    @Test
    void atMostThreeNewGuestsPerNetworkADay() throws Exception {
        for (int i = 0; i < 3; i++) {
            startGuest("10.0.0.1").andExpect(status().isCreated());
        }
        startGuest("10.0.0.1")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("GUEST_CREATION_LIMIT_EXCEEDED"));
        startGuest("10.0.0.2").andExpect(status().isCreated());
    }

    @Test
    void anExpiredGuestCannotUseAi() throws Exception {
        String token = guestToken("10.0.0.1");
        jdbc.update("UPDATE guest_sessions SET expires_at = now() - interval '1 minute'");

        execute(token, SELECTED_TEXT)
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("GUEST_EXPIRED"));
    }

    private ResultActions startGuest(String ip) throws Exception {
        return mockMvc.perform(post(GUEST).with(request -> {
            request.setRemoteAddr(ip);
            return request;
        }));
    }

    private String guestToken(String ip) throws Exception {
        return JsonPath.read(startGuest(ip).andReturn().getResponse().getContentAsString(), "$.guestToken");
    }

    private ResultActions execute(String token, String json) throws Exception {
        return mockMvc.perform(post("/api/v1/ai/execute")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON)
                .content(json));
    }

    private ResultActions ask(String token, String scope) throws Exception {
        return mockMvc.perform(post("/api/v1/ai/ask")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"question\":\"What is Redis?\",\"scope\":\"%s\"}".formatted(scope)));
    }
}
