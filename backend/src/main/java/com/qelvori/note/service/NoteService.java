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
    public NoteResponse create(NoteRequest request) {
        Note note = new Note(request.title().strip(), request.content());
        return NoteResponse.from(noteRepository.saveAndFlush(note));
    }

    public PageResponse<NoteResponse> list(Pageable pageable) {
        return PageResponse.from(noteRepository.findAll(pageable), NoteResponse::from);
    }

    public NoteResponse get(UUID id) {
        return NoteResponse.from(findNote(id));
    }

    @Transactional
    public NoteResponse update(UUID id, NoteRequest request) {
        Note note = findNote(id);
        note.update(request.title().strip(), request.content());
        // flush so updatedAt reflects this change in the response
        return NoteResponse.from(noteRepository.saveAndFlush(note));
    }

    @Transactional
    public void delete(UUID id) {
        noteRepository.delete(findNote(id));
    }

    private Note findNote(UUID id) {
        return noteRepository.findById(id).orElseThrow(() -> new NoteNotFoundException(id));
    }
}
