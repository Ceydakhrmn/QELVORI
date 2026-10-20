package com.qelvori.note.repository;

import com.qelvori.note.entity.Note;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

/** Every query is scoped to the owning user; never look a note up by id alone. */
public interface NoteRepository extends JpaRepository<Note, UUID> {

    /** Active (non-trashed) notes; {@code favorite == null} means "any". */
    @Query("""
            select n from Note n
            where n.userId = :userId
              and n.deletedAt is null
              and n.archived = :archived
              and (:favorite is null or n.favorite = :favorite)
            """)
    Page<Note> findActive(UUID userId, boolean archived, Boolean favorite, Pageable pageable);

    Optional<Note> findByIdAndUserIdAndDeletedAtIsNull(UUID id, UUID userId);

    Page<Note> findAllByUserIdAndDeletedAtIsNotNull(UUID userId, Pageable pageable);

    Optional<Note> findByIdAndUserIdAndDeletedAtIsNotNull(UUID id, UUID userId);

    @Modifying
    @Query("delete from Note n where n.userId = :userId and n.deletedAt is not null")
    int deleteTrashed(UUID userId);

    @Modifying
    @Query("delete from Note n where n.deletedAt < :cutoff")
    int deleteTrashedBefore(Instant cutoff);
}
