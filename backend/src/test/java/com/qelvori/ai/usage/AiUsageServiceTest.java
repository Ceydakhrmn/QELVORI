package com.qelvori.ai.usage;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.qelvori.ai.config.AiProperties;
import com.qelvori.ai.exception.AiLimitExceededException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class AiUsageServiceTest {

    private static final Instant NOW = Instant.parse("2026-11-09T15:30:00Z");
    private static final Instant START_OF_DAY = Instant.parse("2026-11-09T00:00:00Z");
    private static final Instant ONE_MINUTE_AGO = NOW.minus(Duration.ofMinutes(1));

    private final AiUsageRepository repository = mock(AiUsageRepository.class);
    private final UUID userId = UUID.randomUUID();
    private final AiUsageService service = new AiUsageService(repository,
            new AiProperties(List.of(), 3, 2, 20000, 2048, Duration.ofSeconds(1), Duration.ofSeconds(5)),
            Clock.fixed(NOW, ZoneOffset.UTC));

    @Test
    void allowsRequestsBelowTheLimits() {
        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(eq(userId), any())).thenReturn(1L);

        assertThatCode(() -> service.requireWithinLimits(userId)).doesNotThrowAnyException();
    }

    @Test
    void blocksWhenTheDailyLimitIsReached() {
        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, START_OF_DAY)).thenReturn(3L);

        assertThatThrownBy(() -> service.requireWithinLimits(userId))
                .isInstanceOf(AiLimitExceededException.class)
                .hasMessage("Daily AI limit of 3 requests reached. Try again tomorrow.");
    }

    @Test
    void blocksWhenThePerMinuteLimitIsReached() {
        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, START_OF_DAY)).thenReturn(2L);
        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, ONE_MINUTE_AGO)).thenReturn(2L);

        assertThatThrownBy(() -> service.requireWithinLimits(userId))
                .isInstanceOf(AiLimitExceededException.class)
                .hasMessage("Too many AI requests. Please wait a minute and try again.");
    }

    @Test
    void theLimitReachedIsNamed() {
        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, START_OF_DAY)).thenReturn(3L);
        assertThatThrownBy(() -> service.requireWithinLimits(userId))
                .isInstanceOfSatisfying(AiLimitExceededException.class,
                        e -> assertThat(e.limit()).isEqualTo(AiLimitExceededException.Limit.DAILY));

        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, START_OF_DAY)).thenReturn(2L);
        when(repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, ONE_MINUTE_AGO)).thenReturn(2L);
        assertThatThrownBy(() -> service.requireWithinLimits(userId))
                .isInstanceOfSatisfying(AiLimitExceededException.class,
                        e -> assertThat(e.limit()).isEqualTo(AiLimitExceededException.Limit.PER_MINUTE));
    }
}
