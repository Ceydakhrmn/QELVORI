package com.qelvori.ghost.repository;

import com.qelvori.ghost.entity.GhostNote;
import com.qelvori.ghost.entity.GhostStatus;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

/** Every query is scoped to the owning user. */
public interface GhostNoteRepository extends JpaRepository<GhostNote, UUID> {

    List<GhostNote> findAllByUserIdAndFolderIdAndStatusOrderByCreatedAtAsc(UUID userId, UUID folderId,
            GhostStatus status);

    Optional<GhostNote> findByIdAndUserId(UUID id, UUID userId);

    @Modifying(flushAutomatically = true)
    @Query("delete from GhostNote g where g.userId = :userId and g.folderId = :folderId and g.status = :status")
    int deleteByStatus(UUID userId, UUID folderId, GhostStatus status);
}
