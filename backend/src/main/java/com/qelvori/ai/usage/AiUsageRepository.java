package com.qelvori.ai.usage;

import java.time.Instant;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AiUsageRepository extends JpaRepository<AiUsage, UUID> {

    long countByUserIdAndCreatedAtGreaterThanEqual(UUID userId, Instant since);
}
