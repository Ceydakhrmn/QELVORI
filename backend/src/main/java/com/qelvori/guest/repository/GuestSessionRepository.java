package com.qelvori.guest.repository;

import com.qelvori.guest.entity.GuestSession;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.transaction.annotation.Transactional;

public interface GuestSessionRepository extends JpaRepository<GuestSession, UUID> {

    long countByIpHashAndCreatedAtGreaterThanEqual(String ipHash, Instant since);

    /**
     * Takes one AI request from today's quota in a single statement, so two requests at the same time
     * cannot both take the last one. Returns 0 when the quota is used up or the session has expired.
     */
    @Transactional
    @Modifying(clearAutomatically = true)
    @Query("""
            update GuestSession g
            set g.dailyAiCount = case when g.aiCountDate = :today then g.dailyAiCount + 1 else 1 end,
                g.aiCountDate = :today
            where g.id = :id
              and g.expiresAt > :now
              and (g.aiCountDate is null or g.aiCountDate <> :today or g.dailyAiCount < :limit)
            """)
    int takeAiRequest(UUID id, LocalDate today, Instant now, int limit);

    /** Gives a request back when the AI call failed, so a failure does not cost the guest a try. */
    @Transactional
    @Modifying(clearAutomatically = true)
    @Query("""
            update GuestSession g
            set g.dailyAiCount = g.dailyAiCount - 1
            where g.id = :id and g.aiCountDate = :today and g.dailyAiCount > 0
            """)
    int giveBackAiRequest(UUID id, LocalDate today);
}
