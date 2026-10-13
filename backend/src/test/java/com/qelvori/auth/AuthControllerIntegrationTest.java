package com.qelvori.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.MACSigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import com.qelvori.AuthTestSupport;
import com.qelvori.AuthTestSupport.Tokens;
import com.qelvori.TestcontainersConfiguration;
import com.qelvori.auth.repository.RefreshTokenRepository;
import com.qelvori.note.repository.NoteRepository;
import com.qelvori.user.entity.User;
import com.qelvori.user.repository.UserRepository;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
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

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class AuthControllerIntegrationTest {

    private static final String AUTH = "/api/v1/auth";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private RefreshTokenRepository refreshTokenRepository;

    @Autowired
    private NoteRepository noteRepository;

    @BeforeEach
    void cleanDatabase() {
        AuthTestSupport.cleanDatabase(noteRepository, refreshTokenRepository, userRepository);
    }

    @Test
    void registerReturns201WithTokensAndUserButNoPassword() throws Exception {
        mockMvc.perform(post(AUTH + "/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(registerJson("Ceyda@Example.COM", AuthTestSupport.PASSWORD, "Ceyda")))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty())
                .andExpect(jsonPath("$.tokenType").value("Bearer"))
                .andExpect(jsonPath("$.expiresIn").value(900))
                .andExpect(jsonPath("$.user.id").isNotEmpty())
                .andExpect(jsonPath("$.user.email").value("ceyda@example.com"))
                .andExpect(jsonPath("$.user.name").value("Ceyda"))
                .andExpect(content().string(not(containsString("password"))));

        User saved = userRepository.findByEmail("ceyda@example.com").orElseThrow();
        assertThat(saved.getPasswordHash()).isNotEqualTo(AuthTestSupport.PASSWORD).startsWith("{bcrypt}");
    }

    @Test
    void registerWithExistingEmailReturns409CaseInsensitively() throws Exception {
        AuthTestSupport.register(mockMvc, "taken@example.com");

        mockMvc.perform(post(AUTH + "/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(registerJson("TAKEN@example.com", AuthTestSupport.PASSWORD, "Other")))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.detail").value("An account with this email already exists."));

        assertThat(userRepository.count()).isEqualTo(1);
    }

    @Test
    void registerValidatesInput() throws Exception {
        mockMvc.perform(post(AUTH + "/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(registerJson("not-an-email", "short", "")))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.email").value("Email must be a valid email address"))
                .andExpect(jsonPath("$.errors.password").value("Password must be between 8 and 72 characters"))
                .andExpect(jsonPath("$.errors.name").value("Name must not be blank"));

        mockMvc.perform(post(AUTH + "/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(registerJson("long@example.com", "a".repeat(73), "Name")))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.password").exists());

        assertThat(userRepository.count()).isZero();
    }

    @Test
    void loginReturnsTokens() throws Exception {
        AuthTestSupport.register(mockMvc, "login@example.com");

        login("LOGIN@example.com", AuthTestSupport.PASSWORD)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty())
                .andExpect(jsonPath("$.user.email").value("login@example.com"));
    }

    @Test
    void loginWithWrongPasswordOrUnknownEmailReturnsSame401() throws Exception {
        AuthTestSupport.register(mockMvc, "login@example.com");

        login("login@example.com", "wrong-password")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.detail").value("Invalid email or password."));
        login("nobody@example.com", AuthTestSupport.PASSWORD)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.detail").value("Invalid email or password."));
    }

    @Test
    void meReturnsCurrentUser() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "me@example.com");

        mockMvc.perform(get(AUTH + "/me").header(HttpHeaders.AUTHORIZATION, tokens.bearer()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(tokens.userId()))
                .andExpect(jsonPath("$.email").value("me@example.com"))
                .andExpect(jsonPath("$.name").value("Test User"));
    }

    @Test
    void meRejectsMissingInvalidForgedAndExpiredTokens() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "me@example.com");

        mockMvc.perform(get(AUTH + "/me"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.title").value("Unauthorized"));
        mockMvc.perform(get(AUTH + "/me").header(HttpHeaders.AUTHORIZATION, "Bearer garbage"))
                .andExpect(status().isUnauthorized());
        // a refresh token is not an access token
        mockMvc.perform(get(AUTH + "/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + tokens.refreshToken()))
                .andExpect(status().isUnauthorized());

        String forged = signedToken("a-completely-different-secret-0123456789", tokens.userId(),
                Instant.now().plusSeconds(600));
        mockMvc.perform(get(AUTH + "/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + forged))
                .andExpect(status().isUnauthorized());

        String expired = signedToken("local-dev-secret-change-me-0123456789abcdef", tokens.userId(),
                Instant.now().minusSeconds(600));
        mockMvc.perform(get(AUTH + "/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + expired))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void refreshRotatesTokens() throws Exception {
        Tokens original = AuthTestSupport.register(mockMvc, "refresh@example.com");

        String body = refresh(original.refreshToken())
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        Tokens rotated = AuthTestSupport.tokens(body);

        assertThat(rotated.refreshToken()).isNotEqualTo(original.refreshToken());
        mockMvc.perform(get(AUTH + "/me").header(HttpHeaders.AUTHORIZATION, rotated.bearer()))
                .andExpect(status().isOk());
        // the rotated refresh token keeps working
        refresh(rotated.refreshToken()).andExpect(status().isOk());
    }

    @Test
    void reusingARotatedRefreshTokenRevokesAllSessions() throws Exception {
        Tokens original = AuthTestSupport.register(mockMvc, "reuse@example.com");
        Tokens rotated = AuthTestSupport.tokens(
                refresh(original.refreshToken()).andReturn().getResponse().getContentAsString());

        refresh(original.refreshToken())
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.detail").value("Refresh token is invalid or expired."));
        // the legitimate-looking newer token is revoked too
        refresh(rotated.refreshToken()).andExpect(status().isUnauthorized());
    }

    @Test
    void unknownRefreshTokenReturns401() throws Exception {
        refresh("does-not-exist").andExpect(status().isUnauthorized());
    }

    @Test
    void logoutRevokesRefreshTokenAndIsIdempotent() throws Exception {
        Tokens tokens = AuthTestSupport.register(mockMvc, "logout@example.com");

        logout(tokens.refreshToken()).andExpect(status().isNoContent());
        refresh(tokens.refreshToken()).andExpect(status().isUnauthorized());

        logout(tokens.refreshToken()).andExpect(status().isNoContent());
        logout("unknown-token").andExpect(status().isNoContent());
    }

    @Test
    void logoutRequiresRefreshToken() throws Exception {
        mockMvc.perform(post(AUTH + "/logout").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.refreshToken").exists());
    }

    private ResultActions login(String email, String password) throws Exception {
        return mockMvc.perform(post(AUTH + "/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"%s\",\"password\":\"%s\"}".formatted(email, password)));
    }

    private ResultActions refresh(String refreshToken) throws Exception {
        return mockMvc.perform(post(AUTH + "/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content(refreshJson(refreshToken)));
    }

    private ResultActions logout(String refreshToken) throws Exception {
        return mockMvc.perform(post(AUTH + "/logout")
                .contentType(MediaType.APPLICATION_JSON)
                .content(refreshJson(refreshToken)));
    }

    private static String registerJson(String email, String password, String name) {
        return "{\"email\":\"%s\",\"password\":\"%s\",\"name\":\"%s\"}".formatted(email, password, name);
    }

    private static String refreshJson(String refreshToken) {
        return "{\"refreshToken\":\"%s\"}".formatted(refreshToken);
    }

    private static String signedToken(String secret, String subject, Instant expiresAt) throws Exception {
        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .issuer("qelvori")
                .subject(subject)
                .issueTime(Date.from(expiresAt.minusSeconds(900)))
                .expirationTime(Date.from(expiresAt))
                .build();
        SignedJWT jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.HS256), claims);
        jwt.sign(new MACSigner(secret.getBytes(StandardCharsets.UTF_8)));
        return jwt.serialize();
    }
}
