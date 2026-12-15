package com.qelvori.premium;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.qelvori.AuthTestSupport;
import com.qelvori.TestcontainersConfiguration;
import java.util.List;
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
class PremiumIntegrationTest {

    private static final String PREMIUM = "/api/v1/premium";
    private static final String INTEREST = PREMIUM + "/interest";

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

    private ResultActions join(MockMvc mvc, String body) throws Exception {
        var request = post(INTEREST);
        if (body != null) {
            request = request.contentType(MediaType.APPLICATION_JSON).content(body);
        }
        return mvc.perform(request);
    }

    private List<String> sources() {
        return jdbc.queryForList("SELECT source FROM premium_interest ORDER BY created_at", String.class);
    }

    @Test
    void aUserJoinsAndLeavesTheWaitingList() throws Exception {
        mockMvc.perform(get(PREMIUM)).andExpect(status().isOk()).andExpect(jsonPath("$.interested").value(false));

        join(mockMvc, "{\"source\":\"profile\"}").andExpect(status().isOk())
                .andExpect(jsonPath("$.interested").value(true));
        mockMvc.perform(get(PREMIUM)).andExpect(jsonPath("$.interested").value(true));
        assertThat(sources()).containsExactly("profile");

        mockMvc.perform(delete(INTEREST)).andExpect(status().isNoContent());
        mockMvc.perform(get(PREMIUM)).andExpect(jsonPath("$.interested").value(false));
        assertThat(sources()).isEmpty();

        // leaving again is not an error
        mockMvc.perform(delete(INTEREST)).andExpect(status().isNoContent());
    }

    @Test
    void joiningAgainKeepsTheFirstSource() throws Exception {
        join(mockMvc, "{\"source\":\"daily_limit\"}").andExpect(status().isOk());
        join(mockMvc, "{\"source\":\"profile\"}").andExpect(status().isOk());

        assertThat(sources()).containsExactly("daily_limit");
    }

    @Test
    void theSourceIsOptionalButMustBeKnown() throws Exception {
        join(mockMvc, null).andExpect(status().isOk()).andExpect(jsonPath("$.interested").value(true));
        join(authenticatedAs("second@example.com"), "{}").andExpect(status().isOk());

        join(authenticatedAs("third@example.com"), "{\"source\":\"banner\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.source").value("must be profile or daily_limit"));

        assertThat(sources()).hasSize(2).containsOnlyNulls();
    }

    @Test
    void eachUserHasTheirOwnPlace() throws Exception {
        join(mockMvc, "{\"source\":\"profile\"}");
        MockMvc other = authenticatedAs("other@example.com");

        other.perform(get(PREMIUM)).andExpect(jsonPath("$.interested").value(false));
        other.perform(delete(INTEREST)).andExpect(status().isNoContent());

        mockMvc.perform(get(PREMIUM)).andExpect(jsonPath("$.interested").value(true));
    }

    @Test
    void guestsAndStrangersCannotJoin() throws Exception {
        anonymous.perform(post(INTEREST)).andExpect(status().isUnauthorized());

        String guestToken = JsonPath.read(
                anonymous.perform(post("/api/v1/auth/guest")).andReturn().getResponse().getContentAsString(),
                "$.guestToken");
        anonymous.perform(post(INTEREST).header(HttpHeaders.AUTHORIZATION, "Bearer " + guestToken))
                .andExpect(status().isForbidden());
        assertThat(sources()).isEmpty();
    }
}
