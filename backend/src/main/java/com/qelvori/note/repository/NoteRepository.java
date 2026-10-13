package com.qelvori.note.repository;

import com.qelvori.note.entity.Note;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface NoteRepository extends JpaRepository<Note, UUID> {
}
