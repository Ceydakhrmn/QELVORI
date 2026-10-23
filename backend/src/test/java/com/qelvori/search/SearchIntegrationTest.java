package com.qelvori.search;

import static org.hamcrest.Matchers.containsString;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.TestcontainersConfiguration;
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
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class SearchIntegrationTest {

    private static final String SEARCH = "/api/v1/search";
    private static final String NOTES = "/api/v1/notes";

    @Autowired
    private WebApplicationContext context;

    @Autowired
    private MockMvc anonymous;

    @Autowired
    private JdbcTemplate jdbc;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() throws Exception {
        AuthTestSupport.cleanDatabase(jdbc);
        mockMvc = authenticatedAs("owner@example.com");
    }

    private MockMvc authenticatedAs(String email) throws Exception {
        AuthTestSupport.Tokens tokens = AuthTestSupport.register(anonymous, email);
        return MockMvcBuilders.webAppContextSetup(context)
                .apply(springSecurity())
                .defaultRequest(get("/").header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .build();
    }

    @Test
    void findsNotesByTitleAndContent() throws Exception {
        createNote("Redis", "In-memory data store used for caching.");
        createNote("Spring Boot", "Caching sessions with Redis is easy.");
        createNote("Flutter", "Widgets everywhere.");

        search("redis")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(2))
                // a title match ranks above a content-only match
                .andExpect(jsonPath("$.content[0].title").value("Redis"))
                .andExpect(jsonPath("$.content[1].title").value("Spring Boot"));
    }

    @Test
    void matchesPartialWordsAndRequiresAllWords() throws Exception {
        createNote("Redis cache", "Notes about caching");
        createNote("Redis cluster", "Sharding");

        search("red").andExpect(jsonPath("$.totalElements").value(2));
        search("redis cach").andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Redis cache"));
        search("redis kafka").andExpect(jsonPath("$.totalElements").value(0));
    }

    @Test
    void ignoresCaseAndTurkishCharacters() throws Exception {
        createNote("Şifre güvenliği", "Güçlü şifreler kullan.");
        createNote("Işık", "Fotoğraf çekerken ışık önemli.");
        createNote("İlk notum", "Öğrenme planı");

        search("sifre").andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Şifre güvenliği"));
        search("ŞİFRE").andExpect(jsonPath("$.totalElements").value(1));
        search("IŞIK").andExpect(jsonPath("$.totalElements").value(1));
        search("isik").andExpect(jsonPath("$.totalElements").value(1));
        search("ilk").andExpect(jsonPath("$.totalElements").value(1));
        search("ogrenme").andExpect(jsonPath("$.content[0].title").value("İlk notum"));
    }

    @Test
    void snippetHighlightsMatchesInTheOriginalText() throws Exception {
        createNote("Security", "Bugün şifre güvenliği hakkında not aldım.");

        search("sifre")
                .andExpect(jsonPath("$.content[0].snippet").value(containsString("<mark>şifre</mark>")))
                // search results do not carry the full content
                .andExpect(jsonPath("$.content[0].content").doesNotExist());
    }

    @Test
    void excludesTrashedNotesButIncludesArchivedOnes() throws Exception {
        String trashed = createNote("Kafka trashed", "x");
        String archived = createNote("Kafka archived", "x");
        mockMvc.perform(delete(NOTES + "/" + trashed));
        mockMvc.perform(patch(NOTES + "/" + archived + "/archive")
                .contentType(MediaType.APPLICATION_JSON).content("{\"archived\":true}"));

        search("kafka")
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Kafka archived"))
                .andExpect(jsonPath("$.content[0].archived").value(true));
    }

    @Test
    void reflectsEditedContent() throws Exception {
        String id = createNote("Draft", "about postgres");
        search("postgres").andExpect(jsonPath("$.totalElements").value(1));

        mockMvc.perform(put(NOTES + "/" + id).contentType(MediaType.APPLICATION_JSON)
                .content("{\"title\":\"Draft\",\"content\":\"about mongodb\"}"));

        search("postgres").andExpect(jsonPath("$.totalElements").value(0));
        search("mongodb").andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void canBeNarrowedByFolderAndTag() throws Exception {
        String folder = createJson("/api/v1/folders", "{\"name\":\"Work\"}");
        String tag = createJson("/api/v1/tags", "{\"name\":\"db\"}");
        createJson(NOTES, "{\"title\":\"Redis at work\",\"folderId\":\"%s\",\"tagIds\":[\"%s\"]}"
                .formatted(folder, tag));
        createJson(NOTES, "{\"title\":\"Redis at work too\",\"folderId\":\"%s\"}".formatted(folder));
        createNote("Redis at home", "x");

        search("redis").andExpect(jsonPath("$.totalElements").value(3));
        mockMvc.perform(get(SEARCH).param("q", "redis").param("folderId", folder))
                .andExpect(jsonPath("$.totalElements").value(2));
        mockMvc.perform(get(SEARCH).param("q", "redis").param("tagId", tag))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].tags[0].name").value("db"));
    }

    @Test
    void neverReturnsOtherUsersNotes() throws Exception {
        createNote("Private redis notes", "secret");
        MockMvc other = authenticatedAs("other@example.com");

        other.perform(get(SEARCH).param("q", "redis"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(0));
        search("redis").andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void isPaged() throws Exception {
        for (int i = 1; i <= 3; i++) {
            createNote("Redis " + i, "x");
        }

        mockMvc.perform(get(SEARCH).param("q", "redis").param("size", "2"))
                .andExpect(jsonPath("$.content.length()").value(2))
                .andExpect(jsonPath("$.totalElements").value(3))
                .andExpect(jsonPath("$.totalPages").value(2));
        mockMvc.perform(get(SEARCH).param("q", "redis").param("size", "2").param("page", "1"))
                .andExpect(jsonPath("$.content.length()").value(1));
    }

    @Test
    void specialCharactersAreSafe() throws Exception {
        createNote("C++ & Java", "x");

        search("java & | ! ( :*").andExpect(status().isOk()).andExpect(jsonPath("$.totalElements").value(1));
        search("!!! ???").andExpect(status().isOk()).andExpect(jsonPath("$.totalElements").value(0));
    }

    @Test
    void validatesParameters() throws Exception {
        mockMvc.perform(get(SEARCH)).andExpect(status().isBadRequest());
        search(" ").andExpect(status().isBadRequest());
        search("a".repeat(201)).andExpect(status().isBadRequest());
        mockMvc.perform(get(SEARCH).param("q", "redis").param("size", "1000")).andExpect(status().isBadRequest());
        anonymous.perform(get(SEARCH).param("q", "redis")).andExpect(status().isUnauthorized());
    }

    private ResultActions search(String q) throws Exception {
        return mockMvc.perform(get(SEARCH).param("q", q));
    }

    private String createNote(String title, String content) throws Exception {
        return createJson(NOTES, "{\"title\":\"%s\",\"content\":\"%s\"}".formatted(title, content));
    }

    private String createJson(String url, String json) throws Exception {
        String body = mockMvc.perform(post(url).contentType(MediaType.APPLICATION_JSON).content(json))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }
}
