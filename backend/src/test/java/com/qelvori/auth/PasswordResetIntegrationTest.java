package com.qelvori.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.qelvori.AuthTestSupport;
import com.qelvori.AuthTestSupport.Tokens;
import com.qelvori.TestcontainersConfiguration;
import com.qelvori.auth.service.ResetCodeMailer;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;

@SpringBootTest
@AutoConfigureMockMvc
@Import(TestcontainersConfiguration.class)
class PasswordResetIntegrationTest {

    private static final String EMAIL = "ceyda@example.com";
    private static final String NEW_PASSWORD = "a-brand-new-secret";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbc;

    @MockitoBean
    private ResetCodeMailer mailer;

    @BeforeEach
    void cleanDatabase() {
        AuthTestSupport.cleanDatabase(jdbc);
    }

    @Test
    void resetsThePasswordWithTheEmailedCodeAndSignsOutEveryDevice() throws Exception {
        Tokens before = AuthTestSupport.register(mockMvc, EMAIL);

        forgot(EMAIL).andExpect(status().isNoContent());
        String code = lastCode();
        assertThat(code).matches("\\d{6}");

        verifyCode(EMAIL, code).andExpect(status().isNoContent());
        reset(EMAIL, code, NEW_PASSWORD)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.user.email").value(EMAIL));

        login(AuthTestSupport.PASSWORD).andExpect(status().isUnauthorized());
        login(NEW_PASSWORD).andExpect(status().isOk());
        refresh(before.refreshToken()).andExpect(status().isUnauthorized());
        // the code is used up
        reset(EMAIL, code, "yet-another-secret").andExpect(status().isBadRequest());
    }

    @Test
    void anUnknownEmailGetsTheSameAnswerAndNoEmail() throws Exception {
        forgot("nobody@example.com").andExpect(status().isNoContent());

        verify(mailer, never()).send(anyString(), anyString(), anyString(), anyLong());
        verifyCode("nobody@example.com", "123456")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.code").value("The code is invalid or has expired."));
    }

    @Test
    void aWrongCodeIsRejectedAndFiveMistakesUseUpTheCode() throws Exception {
        AuthTestSupport.register(mockMvc, EMAIL);
        forgot(EMAIL);
        String code = lastCode();
        String wrong = code.equals("000000") ? "111111" : "000000";

        for (int i = 0; i < 5; i++) {
            verifyCode(EMAIL, wrong)
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.errors.code").value("The code is invalid or has expired."));
        }
        // even the right code no longer works
        verifyCode(EMAIL, code).andExpect(status().isBadRequest());
        login(AuthTestSupport.PASSWORD).andExpect(status().isOk());
    }

    @Test
    void anExpiredCodeIsRejected() throws Exception {
        AuthTestSupport.register(mockMvc, EMAIL);
        forgot(EMAIL);
        String code = lastCode();
        jdbc.update("UPDATE password_reset_codes SET expires_at = now() - interval '1 minute'");

        verifyCode(EMAIL, code).andExpect(status().isBadRequest());
    }

    @Test
    void askingAgainTooSoonSendsNothingButLaterANewCodeReplacesTheOld() throws Exception {
        AuthTestSupport.register(mockMvc, EMAIL);
        forgot(EMAIL);
        forgot(EMAIL);
        verify(mailer, times(1)).send(eq(EMAIL), anyString(), anyString(), anyLong());
        String first = lastCode();

        jdbc.update("UPDATE password_reset_codes SET created_at = now() - interval '2 minutes'");
        forgot(EMAIL);
        List<String> codes = allCodes(2);

        verifyCode(EMAIL, codes.get(1)).andExpect(status().isNoContent());
        if (!first.equals(codes.get(1))) {
            verifyCode(EMAIL, first).andExpect(status().isBadRequest());
        }
    }

    @Test
    void validatesTheInput() throws Exception {
        forgot("not-an-email").andExpect(status().isBadRequest());
        verifyCode(EMAIL, "12ab").andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.code").value("Code must be 6 digits"));
        reset(EMAIL, "123456", "short").andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.errors.newPassword").exists());
    }

    private String lastCode() {
        List<String> codes = allCodes(1);
        return codes.getLast();
    }

    private List<String> allCodes(int times) {
        ArgumentCaptor<String> code = ArgumentCaptor.forClass(String.class);
        verify(mailer, times(times)).send(eq(EMAIL), anyString(), code.capture(), anyLong());
        return code.getAllValues();
    }

    private ResultActions forgot(String email) throws Exception {
        return post("/api/v1/auth/forgot-password", "{\"email\":\"%s\"}".formatted(email));
    }

    private ResultActions verifyCode(String email, String code) throws Exception {
        return post("/api/v1/auth/verify-reset-code", "{\"email\":\"%s\",\"code\":\"%s\"}".formatted(email, code));
    }

    private ResultActions reset(String email, String code, String password) throws Exception {
        return post("/api/v1/auth/reset-password",
                "{\"email\":\"%s\",\"code\":\"%s\",\"newPassword\":\"%s\"}".formatted(email, code, password));
    }

    private ResultActions login(String password) throws Exception {
        return post("/api/v1/auth/login", "{\"email\":\"%s\",\"password\":\"%s\"}".formatted(EMAIL, password));
    }

    private ResultActions refresh(String refreshToken) throws Exception {
        return post("/api/v1/auth/refresh", "{\"refreshToken\":\"%s\"}".formatted(refreshToken));
    }

    private ResultActions post(String path, String json) throws Exception {
        return mockMvc.perform(MockMvcRequestBuilders.post(path).contentType(MediaType.APPLICATION_JSON).content(json));
    }
}
