package com.qelvori.ai.usage;

import com.qelvori.ai.config.AiProperties;
import com.qelvori.ai.dto.AiOperation;
import com.qelvori.ai.dto.AiScope;
import com.qelvori.ai.exception.AiLimitExceededException;
import com.qelvori.ai.provider.AiCompletion;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Per-user limits keep the free AI quota from being used up by a few people. The day resets at
 * midnight UTC.
 */
@Service
public class AiUsageService {

    private final AiUsageRepository repository;
    private final AiProperties properties;
    private final Clock clock;

    public AiUsageService(AiUsageRepository repository, AiProperties properties, Clock clock) {
        this.repository = repository;
        this.properties = properties;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public void requireWithinLimits(UUID userId) {
        Instant now = clock.instant();
        if (usedToday(userId) >= properties.dailyLimitPerUser()) {
            throw new AiLimitExceededException(
                    "Daily AI limit of " + properties.dailyLimitPerUser() + " requests reached. Try again tomorrow.",
                    AiLimitExceededException.Limit.DAILY);
        }
        long lastMinute = repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, now.minus(Duration.ofMinutes(1)));
        if (lastMinute >= properties.perMinuteLimitPerUser()) {
            throw new AiLimitExceededException("Too many AI requests. Please wait a minute and try again.",
                    AiLimitExceededException.Limit.PER_MINUTE);
        }
    }

    @Transactional
    public void record(UUID userId, AiScope scope, AiOperation operation, AiCompletion completion) {
        repository.save(new AiUsage(userId, scope, operation, completion.provider(), completion.model(),
                completion.inputTokens(), completion.outputTokens(), clock.instant()));
    }

    @Transactional(readOnly = true)
    public int usedToday(UUID userId) {
        Instant startOfDay = clock.instant().atZone(ZoneOffset.UTC).truncatedTo(ChronoUnit.DAYS).toInstant();
        return (int) repository.countByUserIdAndCreatedAtGreaterThanEqual(userId, startOfDay);
    }

    public int dailyLimit() {
        return properties.dailyLimitPerUser();
    }
}
