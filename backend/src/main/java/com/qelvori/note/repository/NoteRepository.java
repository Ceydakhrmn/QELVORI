package com.qelvori.note.repository;

import com.qelvori.note.entity.Note;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

/** Every query is scoped to the owning user; never look a note up by id alone. */
public interface NoteRepository extends JpaRepository<Note, UUID> {

    /** Active (non-trashed) notes; a {@code null} filter means "any". */
    @Query("""
            select n from Note n
            where n.userId = :userId
              and n.deletedAt is null
              and n.archived = :archived
              and (:favorite is null or n.favorite = :favorite)
              and (:folderId is null or n.folderId = :folderId)
              and (:tagId is null or n.id in (select n2.id from Note n2 join n2.tags t where t.id = :tagId))
            """)
    Page<Note> findActive(UUID userId, boolean archived, Boolean favorite, UUID folderId, UUID tagId,
            Pageable pageable);

    Optional<Note> findByIdAndUserIdAndDeletedAtIsNull(UUID id, UUID userId);

    Page<Note> findAllByUserIdAndDeletedAtIsNotNull(UUID userId, Pageable pageable);

    Optional<Note> findByIdAndUserIdAndDeletedAtIsNotNull(UUID id, UUID userId);

    /** Gives a note the times it was really written; auditing would otherwise stamp it with now. */
    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query(value = "update notes set created_at = :createdAt, updated_at = :updatedAt where id = :id",
            nativeQuery = true)
    int backdate(UUID id, Instant createdAt, Instant updatedAt);

    @Modifying
    @Query("delete from Note n where n.userId = :userId and n.deletedAt is not null")
    int deleteTrashed(UUID userId);

    @Modifying
    @Query("delete from Note n where n.deletedAt < :cutoff")
    int deleteTrashedBefore(Instant cutoff);

    /** The note, locked until the transaction ends, so two incubation steps cannot both add a layer. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select n from Note n where n.id = :id and n.userId = :userId and n.deletedAt is null")
    Optional<Note> findForUpdate(UUID id, UUID userId);

    /** Notes of the user that are incubating and not done yet. */
    @Query("""
            select count(n) from Note n
            where n.userId = :userId and n.deletedAt is null
              and n.incubationStage is not null and n.incubationStage < 3
            """)
    long countIncubating(UUID userId);

    /** Notes whose next layer is due and that were not edited after [editedBefore]. */
    @Query("""
            select n from Note n
            where n.deletedAt is null and n.nextIncubationAt <= :now and n.updatedAt <= :editedBefore
            order by n.nextIncubationAt
            """)
    List<Note> findDueForIncubation(Instant now, Instant editedBefore, Pageable pageable);
}
