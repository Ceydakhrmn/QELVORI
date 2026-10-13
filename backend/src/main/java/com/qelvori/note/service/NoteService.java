package com.qelvori.note.service;

import com.qelvori.note.dto.NoteRequest;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.note.dto.PageResponse;
import com.qelvori.note.entity.Note;
import com.qelvori.note.exception.NoteNotFoundException;
import com.qelvori.note.repository.NoteRepository;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class NoteService {

    private final NoteRepository noteRepository;

    public NoteService(NoteRepository noteRepository) {
        this.noteRepository = noteRepository;
    }

    @Transactional
    public NoteResponse create(UUID userId, NoteRequest request) {
        Note note = new Note(userId, request.title().strip(), request.content());
        return NoteResponse.from(noteRepository.saveAndFlush(note));
    }

    public PageResponse<NoteResponse> list(UUID userId, Pageable pageable) {
        return PageResponse.from(noteRepository.findAllByUserId(userId, pageable), NoteResponse::from);
    }

    public NoteResponse get(UUID userId, UUID id) {
        return NoteResponse.from(findNote(userId, id));
    }

    @Transactional
    public NoteResponse update(UUID userId, UUID id, NoteRequest request) {
        Note note = findNote(userId, id);
        note.update(request.title().strip(), request.content());
        // flush so updatedAt reflects this change in the response
        return NoteResponse.from(noteRepository.saveAndFlush(note));
    }

    @Transactional
    public void delete(UUID userId, UUID id) {
        noteRepository.delete(findNote(userId, id));
    }

    /** Another user's note is reported as not found, so its existence is not revealed. */
    private Note findNote(UUID userId, UUID id) {
        return noteRepository.findByIdAndUserId(id, userId).orElseThrow(() -> new NoteNotFoundException(id));
    }
}
