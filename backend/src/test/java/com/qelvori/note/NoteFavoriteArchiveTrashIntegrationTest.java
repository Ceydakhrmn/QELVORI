package com.qelvori.note;

import static org.assertj.core.api.Assertions.assertThat;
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
import com.qelvori.auth.repository.RefreshTokenRepository;
import com.qelvori.note.entity.Note;
import com.qelvori.note.repository.NoteRepository;
import com.qelvori.note.service.TrashPurgeService;
import com.qelvori.user.repository.UserRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class NoteFavoriteArchiveTrashIntegrationTest {

    private static final String NOTES = "/api/v1/notes";
    private static final String TRASH = NOTES + "/trash";

    @Autowired
    private WebApplicationContext context;

    @Autowired
    private MockMvc anonymous;

    @Autowired
    private NoteRepository noteRepository;

    @Autowired
    private RefreshTokenRepository refreshTokenRepository;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private TrashPurgeService trashPurgeService;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() throws Exception {
        AuthTestSupport.cleanDatabase(noteRepository, refreshTokenRepository, userRepository);
        mockMvc = authenticatedAs(AuthTestSupport.register(anonymous, "owner@example.com"));
    }

    private MockMvc authenticatedAs(AuthTestSupport.Tokens tokens) {
        return MockMvcBuilders.webAppContextSetup(context)
                .apply(springSecurity())
                .defaultRequest(get("/").header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .build();
    }

    @Test
    void newNotesAreNeitherFavoriteNorArchived() throws Exception {
        String id = createNote("Fresh");

        mockMvc.perform(get(NOTES + "/" + id))
                .andExpect(jsonPath("$.favorite").value(false))
                .andExpect(jsonPath("$.archived").value(false))
                .andExpect(jsonPath("$.deletedAt").doesNotExist());
    }

    @Test
    void favoriteCanBeSetAndUnset() throws Exception {
        String id = createNote("Star me");

        favorite(id, true).andExpect(status().isOk()).andExpect(jsonPath("$.favorite").value(true));
        mockMvc.perform(get(NOTES + "/" + id)).andExpect(jsonPath("$.favorite").value(true));

        favorite(id, false).andExpect(status().isOk()).andExpect(jsonPath("$.favorite").value(false));
    }

    @Test
    void listCanBeFilteredByFavorite() throws Exception {
        String starred = createNote("Starred");
        createNote("Plain");
        favorite(starred, true);

        mockMvc.perform(get(NOTES).param("favorite", "true"))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Starred"));
        mockMvc.perform(get(NOTES).param("favorite", "false"))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Plain"));
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(2));
    }

    @Test
    void archivedNotesLeaveTheDefaultListAndAppearInTheArchive() throws Exception {
        String archivedId = createNote("Old project");
        createNote("Current");

        archive(archivedId, true).andExpect(status().isOk()).andExpect(jsonPath("$.archived").value(true));

        mockMvc.perform(get(NOTES))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Current"));
        mockMvc.perform(get(NOTES).param("archived", "true"))
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].title").value("Old project"));
        // archived notes can still be opened and edited
        mockMvc.perform(get(NOTES + "/" + archivedId)).andExpect(status().isOk());

        archive(archivedId, false).andExpect(jsonPath("$.archived").value(false));
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(2));
    }

    @Test
    void favoriteAndArchiveRequireABooleanValue() throws Exception {
        String id = createNote("Note");

        mockMvc.perform(patch(NOTES + "/" + id + "/favorite").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.favorite").exists());
        mockMvc.perform(patch(NOTES + "/" + id + "/archive").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.archived").exists());
    }

    @Test
    void trashedNotesAreHiddenAndCannotBeChanged() throws Exception {
        String id = createNote("Mistake");
        favorite(id, true);
        mockMvc.perform(delete(NOTES + "/" + id)).andExpect(status().isNoContent());

        mockMvc.perform(get(NOTES + "/" + id)).andExpect(status().isNotFound());
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(0));
        mockMvc.perform(get(NOTES).param("favorite", "true")).andExpect(jsonPath("$.totalElements").value(0));
        mockMvc.perform(put(NOTES + "/" + id).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Edit\"}"))
                .andExpect(status().isNotFound());
        favorite(id, false).andExpect(status().isNotFound());
        archive(id, true).andExpect(status().isNotFound());
        // already in the trash
        mockMvc.perform(delete(NOTES + "/" + id)).andExpect(status().isNotFound());
    }

    @Test
    void trashListsDeletedNotesNewestFirst() throws Exception {
        String first = createNote("First");
        String second = createNote("Second");
        createNote("Kept");
        mockMvc.perform(delete(NOTES + "/" + first));
        mockMvc.perform(delete(NOTES + "/" + second));

        mockMvc.perform(get(TRASH))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(2))
                .andExpect(jsonPath("$.content[0].title").value("Second"))
                .andExpect(jsonPath("$.content[0].deletedAt").isNotEmpty())
                .andExpect(jsonPath("$.content[1].title").value("First"));
    }

    @Test
    void onlyKnownFieldsCanBeUsedForSorting() throws Exception {
        mockMvc.perform(get(NOTES).param("sort", "content"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("Unknown sort property: content"));
        mockMvc.perform(get(NOTES).param("sort", "deletedAt")).andExpect(status().isBadRequest());
        mockMvc.perform(get(TRASH).param("sort", "deletedAt,asc")).andExpect(status().isOk());
        mockMvc.perform(get(TRASH).param("sort", "userId")).andExpect(status().isBadRequest());
    }

    @Test
    void restoreBringsANoteBackWithItsFlags() throws Exception {
        String id = createNote("Oops");
        favorite(id, true);
        archive(id, true);
        mockMvc.perform(delete(NOTES + "/" + id));

        mockMvc.perform(post(TRASH + "/" + id + "/restore"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.title").value("Oops"))
                .andExpect(jsonPath("$.favorite").value(true))
                .andExpect(jsonPath("$.archived").value(true))
                .andExpect(jsonPath("$.deletedAt").doesNotExist());

        mockMvc.perform(get(TRASH)).andExpect(jsonPath("$.totalElements").value(0));
        mockMvc.perform(get(NOTES).param("archived", "true")).andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void onlyTrashedNotesCanBeRestoredOrDeletedForGood() throws Exception {
        String active = createNote("Active");

        mockMvc.perform(post(TRASH + "/" + active + "/restore")).andExpect(status().isNotFound());
        mockMvc.perform(delete(TRASH + "/" + active)).andExpect(status().isNotFound());
        assertThat(noteRepository.count()).isEqualTo(1);
    }

    @Test
    void deletePermanentlyRemovesTheNote() throws Exception {
        String id = createNote("Gone");
        mockMvc.perform(delete(NOTES + "/" + id));

        mockMvc.perform(delete(TRASH + "/" + id)).andExpect(status().isNoContent());

        assertThat(noteRepository.count()).isZero();
        mockMvc.perform(post(TRASH + "/" + id + "/restore")).andExpect(status().isNotFound());
    }

    @Test
    void emptyTrashOnlyDeletesTrashedNotesOfTheCurrentUser() throws Exception {
        String trashed = createNote("Trashed");
        createNote("Active");
        mockMvc.perform(delete(NOTES + "/" + trashed));

        MockMvc other = authenticatedAs(AuthTestSupport.register(anonymous, "other@example.com"));
        String othersTrashed = createNote(other, "Other's trashed");
        other.perform(delete(NOTES + "/" + othersTrashed));

        mockMvc.perform(delete(TRASH)).andExpect(status().isNoContent());

        mockMvc.perform(get(TRASH)).andExpect(jsonPath("$.totalElements").value(0));
        mockMvc.perform(get(NOTES)).andExpect(jsonPath("$.totalElements").value(1));
        other.perform(get(TRASH)).andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void usersCannotSeeOrTouchEachOthersTrash() throws Exception {
        String id = createNote("Private");
        mockMvc.perform(delete(NOTES + "/" + id));
        MockMvc other = authenticatedAs(AuthTestSupport.register(anonymous, "other@example.com"));

        other.perform(get(TRASH)).andExpect(jsonPath("$.totalElements").value(0));
        other.perform(post(TRASH + "/" + id + "/restore")).andExpect(status().isNotFound());
        other.perform(delete(TRASH + "/" + id)).andExpect(status().isNotFound());
        other.perform(patch(NOTES + "/" + id + "/favorite").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"favorite\":true}"))
                .andExpect(status().isNotFound());

        mockMvc.perform(get(TRASH)).andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    void purgeDeletesOnlyNotesTrashedLongerThanTheRetention() throws Exception {
        String expired = createNote("Expired");
        String recent = createNote("Recent");
        String active = createNote("Active");
        trashAt(expired, Instant.now().minus(Duration.ofDays(31)));
        trashAt(recent, Instant.now().minus(Duration.ofDays(29)));

        assertThat(trashPurgeService.purgeExpired()).isEqualTo(1);

        assertThat(noteRepository.findById(UUID.fromString(expired))).isEmpty();
        assertThat(noteRepository.findById(UUID.fromString(recent))).isPresent();
        assertThat(noteRepository.findById(UUID.fromString(active))).isPresent();
    }

    private void trashAt(String id, Instant deletedAt) {
        Note note = noteRepository.findById(UUID.fromString(id)).orElseThrow();
        note.moveToTrash(deletedAt);
        noteRepository.saveAndFlush(note);
    }

    private ResultActions favorite(String id, boolean value) throws Exception {
        return mockMvc.perform(patch(NOTES + "/" + id + "/favorite")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"favorite\":" + value + "}"));
    }

    private ResultActions archive(String id, boolean value) throws Exception {
        return mockMvc.perform(patch(NOTES + "/" + id + "/archive")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"archived\":" + value + "}"));
    }

    private String createNote(String title) throws Exception {
        return createNote(mockMvc, title);
    }

    private static String createNote(MockMvc client, String title) throws Exception {
        String body = client.perform(post(NOTES)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"" + title + "\"}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }
}
