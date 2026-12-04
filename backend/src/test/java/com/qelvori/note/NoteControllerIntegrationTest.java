package com.qelvori.note;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.TestcontainersConfiguration;
import com.qelvori.note.repository.NoteRepository;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class NoteControllerIntegrationTest {

    private static final String NOTES = "/api/v1/notes";

    @Autowired
    private WebApplicationContext context;

    /** Sends no credentials. */
    @Autowired
    private MockMvc anonymous;

    @Autowired
    private NoteRepository noteRepository;

    @Autowired
    private JdbcTemplate jdbc;

    /** Sends the access token of the user registered in {@link #setUp()} with every request. */
    private MockMvc mockMvc;

    @BeforeEach
    void setUp() throws Exception {
        AuthTestSupport.cleanDatabase(jdbc);
        AuthTestSupport.Tokens tokens = AuthTestSupport.register(anonymous, "owner@example.com");
        mockMvc = authenticatedAs(tokens);
    }

    private MockMvc authenticatedAs(AuthTestSupport.Tokens tokens) {
        return MockMvcBuilders.webAppContextSetup(context)
                .apply(springSecurity())
                .defaultRequest(get("/").header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .build();
    }

    @Test
    void notesRequireAuthentication() throws Exception {
        anonymous.perform(get(NOTES))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.status").value(401));
        anonymous.perform(post(NOTES).contentType(MediaType.APPLICATION_JSON).content(json("x", "y")))
                .andExpect(status().isUnauthorized());
        anonymous.perform(get(NOTES).header(HttpHeaders.AUTHORIZATION, "Bearer not-a-real-token"))
                .andExpect(status().isUnauthorized());
        assertThat(noteRepository.count()).isZero();
    }

    @Test
    void usersCannotSeeOrChangeEachOthersNotes() throws Exception {
        String ownersNote = createNote("Private", "only mine");
        MockMvc other = authenticatedAs(AuthTestSupport.register(anonymous, "other@example.com"));

        other.perform(get(NOTES))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(0));
        other.perform(get(NOTES + "/" + ownersNote)).andExpect(status().isNotFound());
        other.perform(put(NOTES + "/" + ownersNote)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("Hacked", "x")))
                .andExpect(status().isNotFound());
        other.perform(delete(NOTES + "/" + ownersNote)).andExpect(status().isNotFound());

        mockMvc.perform(get(NOTES + "/" + ownersNote))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.title").value("Private"))
                .andExpect(jsonPath("$.content").value("only mine"));
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void createNoteReturns201WithLocationAndBody() throws Exception {
        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("Spring Security", "# Spring Security\\n\\nAuthentication.")))
                .andExpect(status().isCreated())
                .andExpect(header().string("Location", containsString(NOTES + "/")))
                .andExpect(jsonPath("$.id").isNotEmpty())
                .andExpect(jsonPath("$.title").value("Spring Security"))
                .andExpect(jsonPath("$.content").value("# Spring Security\n\nAuthentication."))
                .andExpect(jsonPath("$.createdAt").isNotEmpty())
                .andExpect(jsonPath("$.updatedAt").isNotEmpty());

        assertThat(noteRepository.count()).isEqualTo(1);
    }

    @Test
    void createNoteAllowsEmptyContent() throws Exception {
        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Empty\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.content").doesNotExist());
    }

    @Test
    void listNotesIsPagedAndSortedByUpdatedAtDescByDefault() throws Exception {
        createNote("First", "a");
        createNote("Second", "b");
        createNote("Third", "c");

        mockMvc.perform(get(NOTES).param("page", "0").param("size", "2"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content.length()").value(2))
                .andExpect(jsonPath("$.content[0].title").value("Third"))
                .andExpect(jsonPath("$.content[1].title").value("Second"))
                .andExpect(jsonPath("$.page").value(0))
                .andExpect(jsonPath("$.size").value(2))
                .andExpect(jsonPath("$.totalElements").value(3))
                .andExpect(jsonPath("$.totalPages").value(2))
                .andExpect(jsonPath("$.last").value(false));

        mockMvc.perform(get(NOTES).param("sort", "title,asc"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].title").value("First"))
                .andExpect(jsonPath("$.content[2].title").value("Third"));
    }

    @Test
    void listNotesCapsPageSize() throws Exception {
        mockMvc.perform(get(NOTES).param("size", "10000"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.size").value(100));
    }

    @Test
    void listNotesWithUnknownSortPropertyReturns400() throws Exception {
        mockMvc.perform(get(NOTES).param("sort", "doesNotExist"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("Unknown sort property: doesNotExist"));
    }

    @Test
    void getNoteReturnsDetail() throws Exception {
        String id = createNote("Redis", "In-memory data store");

        mockMvc.perform(get(NOTES + "/" + id))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(id))
                .andExpect(jsonPath("$.title").value("Redis"))
                .andExpect(jsonPath("$.content").value("In-memory data store"));
    }

    @Test
    void updateNoteReplacesTitleAndContent() throws Exception {
        String id = createNote("Draft", "old");

        mockMvc.perform(put(NOTES + "/" + id)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("Final", "new")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(id))
                .andExpect(jsonPath("$.title").value("Final"))
                .andExpect(jsonPath("$.content").value("new"));

        mockMvc.perform(get(NOTES + "/" + id))
                .andExpect(jsonPath("$.title").value("Final"))
                .andExpect(jsonPath("$.content").value("new"));
    }

    @Test
    void deleteNoteMovesItToTheTrash() throws Exception {
        String id = createNote("Temp", "x");

        mockMvc.perform(delete(NOTES + "/" + id))
                .andExpect(status().isNoContent())
                .andExpect(content().string(""));

        mockMvc.perform(get(NOTES + "/" + id)).andExpect(status().isNotFound());
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(0));
        // still stored, waiting in the trash
        assertThat(noteRepository.count()).isEqualTo(1);
    }

    @Test
    void missingNoteReturns404ForGetUpdateAndDelete() throws Exception {
        String missing = UUID.randomUUID().toString();

        mockMvc.perform(get(NOTES + "/" + missing))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.detail").value("Note not found: " + missing));

        mockMvc.perform(put(NOTES + "/" + missing)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("Title", "c")))
                .andExpect(status().isNotFound());

        mockMvc.perform(delete(NOTES + "/" + missing)).andExpect(status().isNotFound());
    }

    @Test
    void blankTitleReturns400() throws Exception {
        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("   ", "content")))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("Validation failed"))
                .andExpect(jsonPath("$.errors.title").value("Title must not be blank"));

        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"content\":\"no title\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.title").exists());

        assertThat(noteRepository.count()).isZero();
    }

    @Test
    void titleLongerThan200CharactersReturns400() throws Exception {
        String id = createNote("Valid", "c");

        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("a".repeat(201), "c")))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.title").value("Title must be at most 200 characters"));

        mockMvc.perform(put(NOTES + "/" + id)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("a".repeat(201), "c")))
                .andExpect(status().isBadRequest());

        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("a".repeat(200), "c")))
                .andExpect(status().isCreated());
    }

    @Test
    void invalidUuidReturns400() throws Exception {
        mockMvc.perform(get(NOTES + "/not-a-uuid"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("Invalid value for 'id': not-a-uuid"));
    }

    @Test
    void malformedJsonReturns400WithoutTechnicalDetails() throws Exception {
        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\": "))
                .andExpect(status().isBadRequest())
                .andExpect(content().string(not(containsString("Exception"))))
                .andExpect(jsonPath("$.trace").doesNotExist());
    }

    @Test
    void timestampsAreSetOnCreateAndOnlyUpdatedAtChangesOnUpdate() throws Exception {
        Instant before = Instant.now();
        MvcResult created = mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("Timestamps", "v1")))
                .andExpect(status().isCreated())
                .andReturn();
        String body = created.getResponse().getContentAsString();
        String id = JsonPath.read(body, "$.id");
        Instant createdAt = Instant.parse(JsonPath.read(body, "$.createdAt"));
        Instant updatedAt = Instant.parse(JsonPath.read(body, "$.updatedAt"));

        assertThat(createdAt).isAfterOrEqualTo(before.truncatedTo(ChronoUnit.MICROS));
        assertThat(updatedAt).isEqualTo(createdAt);

        // response values match what is persisted
        mockMvc.perform(get(NOTES + "/" + id))
                .andExpect(jsonPath("$.createdAt").value(createdAt.toString()))
                .andExpect(jsonPath("$.updatedAt").value(updatedAt.toString()));

        Thread.sleep(5);

        String updatedBody = mockMvc.perform(put(NOTES + "/" + id)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json("Timestamps", "v2")))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        Instant createdAtAfterUpdate = Instant.parse(JsonPath.read(updatedBody, "$.createdAt"));
        Instant updatedAtAfterUpdate = Instant.parse(JsonPath.read(updatedBody, "$.updatedAt"));

        assertThat(createdAtAfterUpdate).isEqualTo(createdAt);
        assertThat(updatedAtAfterUpdate).isAfter(updatedAt);

        mockMvc.perform(get(NOTES + "/" + id))
                .andExpect(jsonPath("$.createdAt").value(createdAt.toString()))
                .andExpect(jsonPath("$.updatedAt").value(updatedAtAfterUpdate.toString()));
    }

    @Test
    void createKeepsTheTimesANoteWasWrittenAt() throws Exception {
        String body = mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Weekend plans\",\"createdAt\":\"2026-11-26T18:55:56Z\","
                                + "\"updatedAt\":\"2026-11-27T09:00:00Z\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.createdAt").value("2026-11-26T18:55:56Z"))
                .andExpect(jsonPath("$.updatedAt").value("2026-11-27T09:00:00Z"))
                .andReturn().getResponse().getContentAsString();
        String id = JsonPath.read(body, "$.id");

        mockMvc.perform(get(NOTES + "/" + id))
                .andExpect(jsonPath("$.createdAt").value("2026-11-26T18:55:56Z"))
                .andExpect(jsonPath("$.updatedAt").value("2026-11-27T09:00:00Z"));

        // only create reads the times: an edit is stamped with now
        String updated = mockMvc.perform(put(NOTES + "/" + id)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Weekend plans\",\"content\":\"Sunday too\",\"createdAt\":\"2020-01-01T00:00:00Z\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.createdAt").value("2026-11-26T18:55:56Z"))
                .andReturn().getResponse().getContentAsString();
        assertThat(Instant.parse(JsonPath.read(updated, "$.updatedAt")))
                .isAfter(Instant.parse("2026-11-27T09:00:00Z"));
    }

    @Test
    void createDoesNotAcceptTimesInTheFutureOrAnEditBeforeTheNoteExisted() throws Exception {
        Instant before = Instant.now().truncatedTo(ChronoUnit.MICROS);
        String future = mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Future\",\"createdAt\":\"2099-01-01T00:00:00Z\","
                                + "\"updatedAt\":\"2099-01-02T00:00:00Z\"}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        assertThat(Instant.parse(JsonPath.read(future, "$.createdAt"))).isBetween(before, Instant.now());
        assertThat(Instant.parse(JsonPath.read(future, "$.updatedAt"))).isBetween(before, Instant.now());

        mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Odd\",\"createdAt\":\"2026-11-26T18:55:56Z\","
                                + "\"updatedAt\":\"2026-11-01T00:00:00Z\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.updatedAt").value("2026-11-26T18:55:56Z"));
    }

    private String createNote(String title, String content) throws Exception {
        String body = mockMvc.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(title, content)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    private static String json(String title, String content) {
        return "{\"title\":\"" + title + "\",\"content\":\"" + content + "\"}";
    }
}
