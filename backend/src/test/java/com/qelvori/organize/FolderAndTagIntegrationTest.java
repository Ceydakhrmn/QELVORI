package com.qelvori.organize;

import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.TestcontainersConfiguration;
import java.util.Arrays;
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
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class FolderAndTagIntegrationTest {

    private static final String FOLDERS = "/api/v1/folders";
    private static final String TAGS = "/api/v1/tags";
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

    // ---------- folders

    @Test
    void foldersCanBeCreatedListedRenamedAndDeleted() throws Exception {
        String id = createFolder(mockMvc, "Software", "#4F46E5");
        createFolder(mockMvc, "Ideas", null);

        mockMvc.perform(get(FOLDERS))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].name").value("Ideas"))
                .andExpect(jsonPath("$[1].name").value("Software"))
                .andExpect(jsonPath("$[1].color").value("#4F46E5"));

        mockMvc.perform(put(FOLDERS + "/" + id).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Software Dev\",\"color\":\"#10B981\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Software Dev"))
                .andExpect(jsonPath("$.color").value("#10B981"));

        mockMvc.perform(delete(FOLDERS + "/" + id)).andExpect(status().isNoContent());
        mockMvc.perform(get(FOLDERS)).andExpect(jsonPath("$.length()").value(1));
    }

    @Test
    void folderNamesAreUniquePerUserIgnoringCase() throws Exception {
        String software = createFolder(mockMvc, "Software", null);
        String ideas = createFolder(mockMvc, "Ideas", null);

        folderRequest(mockMvc, "software", null).andExpect(status().isConflict())
                .andExpect(jsonPath("$.detail").value("A folder with this name already exists."));
        mockMvc.perform(put(FOLDERS + "/" + ideas).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"SOFTWARE\"}"))
                .andExpect(status().isConflict());
        // keeping its own name on update is fine
        mockMvc.perform(put(FOLDERS + "/" + software).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Software\",\"color\":\"#000000\"}"))
                .andExpect(status().isOk());
        // another user may use the same name
        folderRequest(authenticatedAs("other@example.com"), "Software", null).andExpect(status().isCreated());
    }

    @Test
    void folderInputIsValidated() throws Exception {
        folderRequest(mockMvc, " ", null).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.name").exists());
        folderRequest(mockMvc, "Valid", "blue").andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.color").value("Color must be a hex value like #4F46E5"));
        folderRequest(mockMvc, "a".repeat(101), null).andExpect(status().isBadRequest());
    }

    @Test
    void deletingAFolderKeepsItsNotes() throws Exception {
        String folder = createFolder(mockMvc, "Temp", null);
        String note = createNote("Keep me", folder);

        mockMvc.perform(delete(FOLDERS + "/" + folder)).andExpect(status().isNoContent());

        mockMvc.perform(get(NOTES + "/" + note))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.folderId").doesNotExist());
    }

    // ---------- tags

    @Test
    void tagsCanBeCreatedListedRenamedAndDeleted() throws Exception {
        String java = createTag(mockMvc, "Java");
        createTag(mockMvc, "AI");

        mockMvc.perform(get(TAGS))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].name").value("AI"))
                .andExpect(jsonPath("$[1].name").value("Java"));

        mockMvc.perform(put(TAGS + "/" + java).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Java 25\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Java 25"));

        mockMvc.perform(delete(TAGS + "/" + java)).andExpect(status().isNoContent());
        mockMvc.perform(get(TAGS)).andExpect(jsonPath("$.length()").value(1));
    }

    @Test
    void tagNamesAreUniquePerUserIgnoringCase() throws Exception {
        createTag(mockMvc, "Redis");

        tagRequest(mockMvc, "REDIS").andExpect(status().isConflict())
                .andExpect(jsonPath("$.detail").value("A tag with this name already exists."));
        tagRequest(authenticatedAs("other@example.com"), "Redis").andExpect(status().isCreated());
    }

    @Test
    void deletingATagRemovesItFromNotes() throws Exception {
        String redis = createTag(mockMvc, "Redis");
        String java = createTag(mockMvc, "Java");
        String note = createNote("Cache", null, redis, java);

        mockMvc.perform(delete(TAGS + "/" + redis)).andExpect(status().isNoContent());

        mockMvc.perform(get(NOTES + "/" + note))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tags.length()").value(1))
                .andExpect(jsonPath("$.tags[0].name").value("Java"));
    }

    // ---------- notes with folders and tags

    @Test
    void notesCanBeCreatedWithAFolderAndTags() throws Exception {
        String folder = createFolder(mockMvc, "Software", null);
        String spring = createTag(mockMvc, "Spring");
        String java = createTag(mockMvc, "Java");

        noteRequest(post(NOTES), "Spring Security", folder, spring, java)
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.folderId").value(folder))
                .andExpect(jsonPath("$.tags.length()").value(2))
                .andExpect(jsonPath("$.tags[0].name").value("Java"))
                .andExpect(jsonPath("$.tags[1].name").value("Spring"));
    }

    @Test
    void updateReplacesFolderAndTags() throws Exception {
        String first = createFolder(mockMvc, "First", null);
        String second = createFolder(mockMvc, "Second", null);
        String a = createTag(mockMvc, "a");
        String b = createTag(mockMvc, "b");
        String note = createNote("Note", first, a);

        noteRequest(put(NOTES + "/" + note), "Note", second, b)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.folderId").value(second))
                .andExpect(jsonPath("$.tags.length()").value(1))
                .andExpect(jsonPath("$.tags[0].name").value("b"));

        // leaving them out removes the folder and clears the tags
        mockMvc.perform(put(NOTES + "/" + note).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Note\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.folderId").doesNotExist())
                .andExpect(jsonPath("$.tags.length()").value(0));
    }

    @Test
    void notesCanBeFilteredByFolderAndTag() throws Exception {
        String software = createFolder(mockMvc, "Software", null);
        String ideas = createFolder(mockMvc, "Ideas", null);
        String java = createTag(mockMvc, "Java");
        String ai = createTag(mockMvc, "AI");
        createNote("Spring", software, java);
        createNote("RAG", software, ai);
        createNote("Startup", ideas, ai);
        createNote("Loose", null);

        mockMvc.perform(get(NOTES).param("folderId", software))
                .andExpect(jsonPath("$.totalElements").value(2));
        mockMvc.perform(get(NOTES).param("tagId", ai))
                .andExpect(jsonPath("$.totalElements").value(2));
        mockMvc.perform(get(NOTES).param("folderId", software).param("tagId", ai).param("sort", "title,asc"))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("RAG"));
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(4));
    }

    @Test
    void unknownFolderOrTagOnANoteReturns404() throws Exception {
        String missing = UUID.randomUUID().toString();

        noteRequest(post(NOTES), "Note", missing).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("Folder not found: " + missing));
        noteRequest(post(NOTES), "Note", null, missing).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("Tag not found: " + missing));
    }

    @Test
    void usersCannotUseOrChangeEachOthersFoldersAndTags() throws Exception {
        String folder = createFolder(mockMvc, "Private", null);
        String tag = createTag(mockMvc, "secret");
        MockMvc other = authenticatedAs("other@example.com");

        other.perform(get(FOLDERS)).andExpect(jsonPath("$.length()").value(0));
        other.perform(get(TAGS)).andExpect(jsonPath("$.length()").value(0));
        other.perform(put(FOLDERS + "/" + folder).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Hacked\"}"))
                .andExpect(status().isNotFound());
        other.perform(delete(FOLDERS + "/" + folder)).andExpect(status().isNotFound());
        other.perform(put(TAGS + "/" + tag).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Hacked\"}"))
                .andExpect(status().isNotFound());
        other.perform(delete(TAGS + "/" + tag)).andExpect(status().isNotFound());
        noteRequest(other, post(NOTES), "Sneaky", folder).andExpect(status().isNotFound());
        noteRequest(other, post(NOTES), "Sneaky", null, tag).andExpect(status().isNotFound());

        mockMvc.perform(get(FOLDERS)).andExpect(jsonPath("$[0].name").value("Private"));
        mockMvc.perform(get(TAGS)).andExpect(jsonPath("$[0].name").value("secret"));
    }

    @Test
    void foldersAndTagsRequireAuthentication() throws Exception {
        anonymous.perform(get(FOLDERS)).andExpect(status().isUnauthorized());
        anonymous.perform(get(TAGS)).andExpect(status().isUnauthorized());
    }

    // ---------- helpers

    private static ResultActions folderRequest(MockMvc client, String name, String color) throws Exception {
        String body = color == null
                ? "{\"name\":\"%s\"}".formatted(name)
                : "{\"name\":\"%s\",\"color\":\"%s\"}".formatted(name, color);
        return client.perform(post(FOLDERS).contentType(MediaType.APPLICATION_JSON).content(body));
    }

    private static String createFolder(MockMvc client, String name, String color) throws Exception {
        String body = folderRequest(client, name, color)
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    private static ResultActions tagRequest(MockMvc client, String name) throws Exception {
        return client.perform(post(TAGS).contentType(MediaType.APPLICATION_JSON)
                .content("{\"name\":\"%s\"}".formatted(name)));
    }

    private static String createTag(MockMvc client, String name) throws Exception {
        String body = tagRequest(client, name)
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    private ResultActions noteRequest(
            MockHttpServletRequestBuilder request,
            String title, String folderId, String... tagIds) throws Exception {
        return noteRequest(mockMvc, request, title, folderId, tagIds);
    }

    private static ResultActions noteRequest(MockMvc client,
            MockHttpServletRequestBuilder request,
            String title, String folderId, String... tagIds) throws Exception {
        String tags = String.join(",", Arrays.stream(tagIds).map(id -> "\"" + id + "\"").toList());
        String folder = folderId == null ? "null" : "\"" + folderId + "\"";
        return client.perform(request.contentType(MediaType.APPLICATION_JSON)
                .content("{\"title\":\"%s\",\"folderId\":%s,\"tagIds\":[%s]}".formatted(title, folder, tags)));
    }

    private String createNote(String title, String folderId, String... tagIds) throws Exception {
        String body = noteRequest(post(NOTES), title, folderId, tagIds)
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }
}
