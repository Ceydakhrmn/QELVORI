package com.qelvori.auth.service;

import com.qelvori.auth.entity.PasswordResetCode;
import com.qelvori.auth.exception.InvalidResetCodeException;
import com.qelvori.auth.repository.PasswordResetCodeRepository;
import com.qelvori.user.entity.User;
import com.qelvori.user.repository.UserRepository;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Locale;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** "Forgot password": a 6-digit code by email, then a new password. */
@Service
public class PasswordResetService {

    static final Duration CODE_TTL = Duration.ofMinutes(10);
    static final int MAX_ATTEMPTS = 5;
    // a new code is not sent more often than this, so the endpoint cannot be used to flood a mailbox
    static final Duration RESEND_AFTER = Duration.ofMinutes(1);

    private final UserRepository userRepository;
    private final PasswordResetCodeRepository codeRepository;
    private final PasswordEncoder passwordEncoder;
    private final RefreshTokenService refreshTokenService;
    private final ResetCodeMailer mailer;
    private final Clock clock;
    private final SecureRandom random = new SecureRandom();

    public PasswordResetService(UserRepository userRepository, PasswordResetCodeRepository codeRepository,
            PasswordEncoder passwordEncoder, RefreshTokenService refreshTokenService, ResetCodeMailer mailer,
            Clock clock) {
        this.userRepository = userRepository;
        this.codeRepository = codeRepository;
        this.passwordEncoder = passwordEncoder;
        this.refreshTokenService = refreshTokenService;
        this.mailer = mailer;
        this.clock = clock;
    }

    /** Sends a code if the email has an account. The caller answers the same either way. */
    @Transactional
    public void sendCode(String email) {
        userRepository.findByEmail(normalize(email)).ifPresent(user -> {
            Instant now = clock.instant();
            boolean tooSoon = codeRepository.findFirstByUserIdOrderByCreatedAtDesc(user.getId())
                    .map(last -> last.getCreatedAt().plus(RESEND_AFTER).isAfter(now))
                    .orElse(false);
            if (tooSoon) {
                return;
            }
            String code = "%06d".formatted(random.nextInt(1_000_000));
            codeRepository.retireAllForUser(user.getId(), now);
            codeRepository.save(new PasswordResetCode(user.getId(), passwordEncoder.encode(code), now,
                    now.plus(CODE_TTL)));
            mailer.send(user.getEmail(), user.getName(), code, CODE_TTL.toMinutes());
        });
    }

    /** Checks the code without using it up, so the app can move on to the new-password step. */
    @Transactional(noRollbackFor = InvalidResetCodeException.class)
    public void verify(String email, String code) {
        check(email, code);
    }

    /**
     * Sets the new password, uses up the code and signs out every device. Returns the user so the
     * caller can sign this device in.
     */
    @Transactional(noRollbackFor = InvalidResetCodeException.class)
    public User reset(String email, String code, String newPassword) {
        Checked checked = check(email, code);
        checked.code().markUsed(clock.instant());
        checked.user().changePassword(passwordEncoder.encode(newPassword));
        refreshTokenService.revokeAll(checked.user().getId());
        return checked.user();
    }

    private Checked check(String email, String code) {
        User user = userRepository.findByEmail(normalize(email)).orElseThrow(InvalidResetCodeException::new);
        PasswordResetCode current = codeRepository.findFirstByUserIdOrderByCreatedAtDesc(user.getId())
                .filter(c -> c.isUsable(clock.instant(), MAX_ATTEMPTS))
                .orElseThrow(InvalidResetCodeException::new);
        if (!passwordEncoder.matches(code, current.getCodeHash())) {
            current.countAttempt();
            throw new InvalidResetCodeException();
        }
        return new Checked(user, current);
    }

    private static String normalize(String email) {
        return email.strip().toLowerCase(Locale.ROOT);
    }

    private record Checked(User user, PasswordResetCode code) {
    }
}
