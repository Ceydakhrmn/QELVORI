package com.qelvori.note.repository;

import com.qelvori.note.entity.Note;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

/** Every query is scoped to the owning user; never look a note up by id alone. */
public interface NoteRepository extends JpaRepository<Note, UUID> {

    Page<Note> findAllByUserId(UUID userId, Pageable pageable);

    Optional<Note> findByIdAndUserId(UUID id, UUID userId);
}
