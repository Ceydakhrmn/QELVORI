package com.qelvori.note.controller;

import com.qelvori.note.dto.NoteRequest;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.note.dto.PageResponse;
import com.qelvori.note.service.NoteService;
import com.qelvori.security.CurrentUserId;
import jakarta.validation.Valid;
import java.net.URI;
import java.util.UUID;
import org.springdoc.core.annotations.ParameterObject;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

@RestController
@RequestMapping("/api/v1/notes")
public class NoteController {

    private final NoteService noteService;

    public NoteController(NoteService noteService) {
        this.noteService = noteService;
    }

    @PostMapping
    public ResponseEntity<NoteResponse> create(
            @CurrentUserId UUID userId, @Valid @RequestBody NoteRequest request) {
        NoteResponse created = noteService.create(userId, request);
        URI location = ServletUriComponentsBuilder.fromCurrentRequest()
                .path("/{id}")
                .buildAndExpand(created.id())
                .toUri();
        return ResponseEntity.created(location).body(created);
    }

    @GetMapping
    public PageResponse<NoteResponse> list(
            @CurrentUserId UUID userId,
            @ParameterObject @PageableDefault(size = 20, sort = "updatedAt", direction = Sort.Direction.DESC) Pageable pageable) {
        return noteService.list(userId, pageable);
    }

    @GetMapping("/{id}")
    public NoteResponse get(@CurrentUserId UUID userId, @PathVariable UUID id) {
        return noteService.get(userId, id);
    }

    @PutMapping("/{id}")
    public NoteResponse update(
            @CurrentUserId UUID userId, @PathVariable UUID id, @Valid @RequestBody NoteRequest request) {
        return noteService.update(userId, id, request);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@CurrentUserId UUID userId, @PathVariable UUID id) {
        noteService.delete(userId, id);
        return ResponseEntity.noContent().build();
    }
}
