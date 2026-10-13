package com.qelvori;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.auth.repository.RefreshTokenRepository;
import com.qelvori.note.repository.NoteRepository;
import com.qelvori.user.repository.UserRepository;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

public final class AuthTestSupport {

    public static final String PASSWORD = "correct-horse-battery";

    private AuthTestSupport() {
    }

    public record Tokens(String accessToken, String refreshToken, String userId) {

        public String bearer() {
            return "Bearer " + accessToken;
        }
    }

    public static Tokens register(MockMvc mockMvc, String email) throws Exception {
        String body = mockMvc.perform(post("/api/v1/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"%s\",\"password\":\"%s\",\"name\":\"Test User\"}"
                                .formatted(email, PASSWORD)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return tokens(body);
    }

    public static Tokens tokens(String authResponseBody) {
        return new Tokens(
                JsonPath.read(authResponseBody, "$.accessToken"),
                JsonPath.read(authResponseBody, "$.refreshToken"),
                JsonPath.read(authResponseBody, "$.user.id"));
    }

    public static void cleanDatabase(
            NoteRepository notes, RefreshTokenRepository refreshTokens, UserRepository users) {
        notes.deleteAllInBatch();
        refreshTokens.deleteAllInBatch();
        users.deleteAllInBatch();
    }
}
