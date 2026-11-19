package com.qelvori.auth.repository;

import com.qelvori.auth.entity.PasswordResetCode;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface PasswordResetCodeRepository extends JpaRepository<PasswordResetCode, UUID> {

    /** The newest code of the user, used or not. */
    Optional<PasswordResetCode> findFirstByUserIdOrderByCreatedAtDesc(UUID userId);

    /** Retires every open code of the user, so only the newest one works. */
    @Modifying
    @Query("update PasswordResetCode c set c.usedAt = :now where c.userId = :userId and c.usedAt is null")
    int retireAllForUser(UUID userId, Instant now);
}
