package com.qelvori.ghost;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.AuthTestSupport.Tokens;
import com.qelvori.TestcontainersConfiguration;
import com.qelvori.ai.provider.AiClient;
import com.qelvori.ai.provider.AiCompletion;
import com.qelvori.ai.provider.AiPrompt;
import java.util.concurrent.atomic.AtomicReference;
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
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class GhostIntegrationTest {

    /** n1 is "Database", n2 "Pricing", n3 "Screens": the most recently edited note comes first. */
    private static final String GAPS = """
            {"gaps": [
              {"topic": "Security", "reason": "You wrote about the database but not about security.",
               "questions": ["Who can see the data?", "How are passwords kept?", "What if a laptop is lost?"],
               "based_on": ["n1", "n3"]},
              {"topic": "pricing!", "reason": "x", "questions": ["a?", "b?", "c?"], "based_on": ["n2"]},
              {"topic": "Testing", "reason": "Nothing says how it is tested.",
               "questions": ["Which tests?", "Who tests?", "When?"], "based_on": ["n2"]},
              {"topic": "Tests", "reason": "x", "questions": ["a?", "b?", "c?"], "based_on": ["n3"]},
              {"topic": "Legal permissions", "reason": "x", "questions": ["a?", "b?", "c?"], "based_on": ["n9"]}
            ]}""";

    private static final String RESCAN = """
            {"gaps": [
              {"topic": " SECURITY ", "reason": "Again.", "questions": ["a?", "b?", "c?"], "based_on": ["n1"]},
              {"topic": "Launch plan", "reason": "No launch date anywhere.",
               "questions": ["When?", "Where?", "Who?"], "based_on": ["n1"]}
            ]}""";

    private static final String DRAFT = "# Security plan\n\n## Data\n- Passwords are hashed.";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbc;

    @MockitoBean
    private AiClient aiClient;

    private final AtomicReference<String> scanAnswer = new AtomicReference<>(GAPS);

    @BeforeEach
    void setUp() {
        AuthTestSupport.cleanDatabase(jdbc);
        scanAnswer.set(GAPS);
        when(aiClient.isAvailable()).thenReturn(true);
        when(aiClient.complete(any())).thenAnswer(invocation -> {
            AiPrompt prompt = invocation.getArgument(0);
            String answer = prompt.system().contains("gap radar") ? scanAnswer.get() : DRAFT;
            return new AiCompletion(answer, "groq", "test-model", 200, 150);
        });
    }

    @Test
    void aScanKeepsOnlyRealUncoveredDistinctGapsAndStoresThem() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String folder = projectFolder(tokens);

        scan(tokens, folder)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.ghosts.length()").value(2))
                .andExpect(jsonPath("$.ghosts[0].topic").value("Security"))
                .andExpect(jsonPath("$.ghosts[0].status").value("open"))
                .andExpect(jsonPath("$.ghosts[0].folderId").value(folder))
                .andExpect(jsonPath("$.ghosts[0].questions.length()").value(3))
                .andExpect(jsonPath("$.ghosts[0].basedOn[0].title").value("Database"))
                .andExpect(jsonPath("$.ghosts[0].basedOn[1].title").value("Screens"))
                .andExpect(jsonPath("$.ghosts[1].topic").value("Testing"))
                .andExpect(jsonPath("$.changedSinceScan").value(false))
                .andExpect(jsonPath("$.scannedAt").isNotEmpty());

        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient).complete(prompt.capture());
        assertThat(prompt.getValue().user()).contains("<folder>Coffee app</folder>", "<note ref=\"n1\">",
                "# Pricing", "9 euro a month");
        assertThat(jdbc.queryForObject("SELECT operation FROM ai_usage", String.class)).isEqualTo("GAP_SCAN");
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ghost_notes", Integer.class)).isEqualTo(2);
        // no new note: ghosts are not notes (three in the folder, one elsewhere)
        assertThat(jdbc.queryForObject("SELECT count(*) FROM notes", Integer.class)).isEqualTo(4);

        // listing costs nothing and says when the folder changed
        list(tokens, folder).andExpect(jsonPath("$.ghosts.length()").value(2))
                .andExpect(jsonPath("$.changedSinceScan").value(false));
        createNote(tokens, "Roadmap", "Q1 beta", folder);
        list(tokens, folder).andExpect(jsonPath("$.changedSinceScan").value(true));
        verify(aiClient).complete(any());
    }

    @Test
    void aDismissedTopicIsNotSuggestedAgainWhateverItsSpelling() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String folder = projectFolder(tokens);
        String security = JsonPath.read(scan(tokens, folder).andReturn().getResponse().getContentAsString(),
                "$.ghosts[0].id");

        mockMvc.perform(delete("/api/v1/folders/{f}/ghosts/{g}", folder, security)
                        .header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .andExpect(status().isNoContent());
        list(tokens, folder).andExpect(jsonPath("$.ghosts.length()").value(1))
                .andExpect(jsonPath("$.ghosts[0].topic").value("Testing"));

        scanAnswer.set(RESCAN);
        scan(tokens, folder)
                .andExpect(status().isOk())
                // " SECURITY " is the dismissed topic; the open "Testing" is replaced
                .andExpect(jsonPath("$.ghosts.length()").value(1))
                .andExpect(jsonPath("$.ghosts[0].topic").value("Launch plan"));
        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient, org.mockito.Mockito.times(2)).complete(prompt.capture());
        assertThat(prompt.getValue().user()).contains("<dismissed>\n- Security\n</dismissed>");
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ghost_notes WHERE status = 'DISMISSED'", Integer.class))
                .isEqualTo(1);
    }

    @Test
    void aDraftBecomesANoteInTheFolderAndFillsTheGhost() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String folder = projectFolder(tokens);
        String security = JsonPath.read(scan(tokens, folder).andReturn().getResponse().getContentAsString(),
                "$.ghosts[0].id");

        String body = draft(tokens, security, "{\"answers\": [\"Only the owner\", \"\", \"Remote wipe\"]}")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.title").value("Security plan"))
                .andExpect(jsonPath("$.folderId").value(folder))
                .andReturn().getResponse().getContentAsString();
        assertThat(JsonPath.<String>read(body, "$.content")).startsWith("> **Draft** · Vori wrote this")
                .contains("## Data\n- Passwords are hashed.");

        ArgumentCaptor<AiPrompt> prompt = ArgumentCaptor.forClass(AiPrompt.class);
        verify(aiClient, org.mockito.Mockito.times(2)).complete(prompt.capture());
        assertThat(prompt.getValue().user()).contains("<gap topic=\"Security\">",
                "<question>Who can see the data?</question>\n<answer>Only the owner</answer>",
                "<answer>(no answer)</answer>", "# Database");
        assertThat(jdbc.queryForList("SELECT operation FROM ai_usage ORDER BY created_at", String.class))
                .containsExactly("GAP_SCAN", "GHOST_DRAFT");
        assertThat(jdbc.queryForObject("SELECT status FROM ghost_notes WHERE id = ?::uuid", String.class, security))
                .isEqualTo("FILLED");
        // the draft fills the gap; the folder does not count as changed since the scan
        list(tokens, folder).andExpect(jsonPath("$.ghosts.length()").value(1))
                .andExpect(jsonPath("$.changedSinceScan").value(false));
        // a filled ghost cannot be drafted or dismissed again
        draft(tokens, security, null).andExpect(status().isNotFound());
        mockMvc.perform(delete("/api/v1/folders/{f}/ghosts/{g}", folder, security)
                        .header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .andExpect(status().isNotFound());
    }

    @Test
    void onlyTheUsersOwnFolderWithEnoughNotes() throws Exception {
        Tokens owner = AuthTestSupport.register(mockMvc, "owner@example.com");
        Tokens other = AuthTestSupport.register(mockMvc, "other@example.com");
        String folder = projectFolder(owner);
        String ghost = JsonPath.read(scan(owner, folder).andReturn().getResponse().getContentAsString(),
                "$.ghosts[0].id");
        String lonely = createFolder(other, "Lonely");
        createNote(other, "Only one", "Text", lonely);
        createNote(other, "Empty", " ", lonely);

        scan(other, folder).andExpect(status().isNotFound());
        list(other, folder).andExpect(status().isNotFound());
        draft(other, ghost, null).andExpect(status().isNotFound());
        mockMvc.perform(delete("/api/v1/folders/{f}/ghosts/{g}", folder, ghost)
                        .header(HttpHeaders.AUTHORIZATION, other.bearer()))
                .andExpect(status().isNotFound());
        scan(other, lonely)
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("Add at least two notes with text to this folder first."));
        verify(aiClient, org.mockito.Mockito.times(1)).complete(any());
    }

    @Test
    void anUnreadableAnswerIsAnErrorNotCountedAndKeepsTheGhosts() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String folder = projectFolder(tokens);
        scan(tokens, folder).andExpect(status().isOk());
        scanAnswer.set("Sorry, no JSON today.");

        scan(tokens, folder).andExpect(status().isServiceUnavailable());
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ai_usage", Integer.class)).isEqualTo(1);
        list(tokens, folder).andExpect(jsonPath("$.ghosts.length()").value(2));
    }

    @Test
    void deletingTheFolderDeletesItsGhosts() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String folder = projectFolder(tokens);
        scan(tokens, folder).andExpect(status().isOk());

        mockMvc.perform(delete("/api/v1/folders/{id}", folder).header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .andExpect(status().isNoContent());
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ghost_notes", Integer.class)).isZero();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ghost_scans", Integer.class)).isZero();
    }

    @Test
    void aGuestSendsTheFolderAndNothingIsStored() throws Exception {
        String guest = "Bearer " + JsonPath.read(
                mockMvc.perform(post("/api/v1/auth/guest")).andReturn().getResponse().getContentAsString(),
                "$.guestToken");
        String folder = """
                {"folderName": "Coffee app", "dismissedTopics": ["testing"], "notes": [
                  {"id": "local-1", "title": "Database", "content": "Postgres"},
                  {"id": "local-2", "title": "Pricing", "content": "9 euro a month"},
                  {"id": "local-3", "title": "Screens", "content": "Home, cart"}]}""";

        postJson(guest, "/api/v1/ai/folders/gaps", folder)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.ghosts.length()").value(1))
                .andExpect(jsonPath("$.ghosts[0].topic").value("Security"))
                .andExpect(jsonPath("$.ghosts[0].basedOn[0].id").value("local-1"))
                .andExpect(jsonPath("$.ghosts[0].folderId").doesNotExist());
        postJson(guest, "/api/v1/ai/ghosts/draft", """
                {"folderName": "Coffee app", "topic": "Security", "reason": "Missing",
                 "questions": ["Who?", "How?", "What if?"], "answers": ["Only me"],
                 "notes": [{"id": "local-1", "title": "Database", "content": "Postgres"}]}""")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.title").value("Security plan"))
                .andExpect(jsonPath("$.content").value(org.hamcrest.Matchers.startsWith("> **Draft**")));
        assertThat(jdbc.queryForObject("SELECT count(*) FROM ghost_notes", Integer.class)).isZero();
        assertThat(jdbc.queryForObject("SELECT daily_ai_count FROM guest_sessions", Integer.class)).isEqualTo(2);

        // too few notes is refused before any AI request
        postJson(guest, "/api/v1/ai/folders/gaps", """
                {"folderName": "Tiny", "notes": [{"id": "x", "title": "A", "content": "B"}]}""")
                .andExpect(status().isBadRequest());
        // a guest's folders are on the device, so the endpoints with ids are closed
        mockMvc.perform(get("/api/v1/folders/{id}/ghosts", "00000000-0000-0000-0000-000000000001")
                        .header(HttpHeaders.AUTHORIZATION, guest))
                .andExpect(status().isForbidden());
        postJson(guest, "/api/v1/ai/folders/gaps", folder).andExpect(status().isOk());
        postJson(guest, "/api/v1/ai/folders/gaps", folder)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("GUEST_AI_LIMIT_EXCEEDED"));
    }

    @Test
    void signedInUsersUseTheEndpointsWithIds() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");

        postJson(tokens.bearer(), "/api/v1/ai/folders/gaps",
                "{\"folderName\": \"A\", \"notes\": [{\"id\": \"1\", \"content\": \"a\"}, {\"id\": \"2\", \"content\": \"b\"}]}")
                .andExpect(status().isBadRequest());
        verify(aiClient, never()).complete(any());
    }

    @Test
    void theAiLimitsApply() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "ceyda@example.com");
        String folder = projectFolder(tokens);
        for (int i = 0; i < 10; i++) {
            scan(tokens, folder).andExpect(status().isOk());
        }

        scan(tokens, folder)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.limit").value("per_minute"));
    }

    /** "Coffee app" with three notes; "Database" is edited last, so it is n1 in the scan. */
    private String projectFolder(Tokens tokens) throws Exception {
        String folder = createFolder(tokens, "Coffee app");
        createNote(tokens, "Screens", "Home, cart and checkout", folder);
        createNote(tokens, "Pricing", "9 euro a month", folder);
        String database = createNote(tokens, "Database", "Postgres with three tables", folder);
        mockMvc.perform(put("/api/v1/notes/{id}", database)
                        .header(HttpHeaders.AUTHORIZATION, tokens.bearer())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Database\",\"content\":\"Postgres with four tables\",\"folderId\":\"%s\"}"
                                .formatted(folder)))
                .andExpect(status().isOk());
        createNote(tokens, "Elsewhere", "Not in the folder", null);
        return folder;
    }

    private String createFolder(Tokens tokens, String name) throws Exception {
        return JsonPath.read(postJson(tokens.bearer(), "/api/v1/folders", "{\"name\":\"%s\"}".formatted(name))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString(), "$.id");
    }

    private String createNote(Tokens tokens, String title, String content, String folderId) throws Exception {
        String folder = folderId == null ? "null" : "\"" + folderId + "\"";
        return JsonPath.read(postJson(tokens.bearer(), "/api/v1/notes",
                        "{\"title\":\"%s\",\"content\":\"%s\",\"folderId\":%s}".formatted(title, content, folder))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString(), "$.id");
    }

    private ResultActions scan(Tokens tokens, String folder) throws Exception {
        return mockMvc.perform(post("/api/v1/ai/folders/{id}/gaps", folder)
                .header(HttpHeaders.AUTHORIZATION, tokens.bearer()));
    }

    private ResultActions list(Tokens tokens, String folder) throws Exception {
        return mockMvc.perform(get("/api/v1/folders/{id}/ghosts", folder)
                .header(HttpHeaders.AUTHORIZATION, tokens.bearer()));
    }

    private ResultActions draft(Tokens tokens, String ghost, String json) throws Exception {
        MockHttpServletRequestBuilder request = post("/api/v1/ai/ghosts/{id}/draft", ghost)
                .header(HttpHeaders.AUTHORIZATION, tokens.bearer());
        if (json != null) {
            request.contentType(MediaType.APPLICATION_JSON).content(json);
        }
        return mockMvc.perform(request);
    }

    private ResultActions postJson(String bearer, String path, String json) throws Exception {
        return mockMvc.perform(post(path)
                .header(HttpHeaders.AUTHORIZATION, bearer)
                .contentType(MediaType.APPLICATION_JSON)
                .content(json));
    }
}
