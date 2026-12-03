package com.qelvori.note.controller;

import com.qelvori.ai.incubation.IncubationService;
import com.qelvori.note.dto.ArchiveRequest;
import com.qelvori.note.dto.FavoriteRequest;
import com.qelvori.note.dto.NoteRequest;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.note.dto.PageResponse;
import com.qelvori.note.service.NoteFilter;
import com.qelvori.note.service.NoteService;
import com.qelvori.security.CurrentUserId;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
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
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

@RestController
@RequestMapping("/api/v1/notes")
public class NoteController {

    private final NoteService noteService;
    private final IncubationService incubation;

    public NoteController(NoteService noteService, IncubationService incubation) {
        this.noteService = noteService;
        this.incubation = incubation;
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

    @Operation(summary = "List active notes", description = "Notes in the trash are never included.")
    @GetMapping
    public PageResponse<NoteResponse> list(
            @CurrentUserId UUID userId,
            @Parameter(description = "true lists the archive instead of the regular notes")
            @RequestParam(defaultValue = "false") boolean archived,
            @Parameter(description = "true only favorites, false only non-favorites, omit for both")
            @RequestParam(required = false) Boolean favorite,
            @Parameter(description = "only notes in this folder")
            @RequestParam(required = false) UUID folderId,
            @Parameter(description = "only notes with this tag")
            @RequestParam(required = false) UUID tagId,
            @ParameterObject @PageableDefault(size = 20, sort = "updatedAt", direction = Sort.Direction.DESC)
            Pageable pageable) {
        return noteService.list(userId, new NoteFilter(archived, favorite, folderId, tagId), pageable);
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

    @PatchMapping("/{id}/favorite")
    public NoteResponse setFavorite(
            @CurrentUserId UUID userId, @PathVariable UUID id, @Valid @RequestBody FavoriteRequest request) {
        return noteService.setFavorite(userId, id, request.favorite());
    }

    @PatchMapping("/{id}/archive")
    public NoteResponse setArchived(
            @CurrentUserId UUID userId, @PathVariable UUID id, @Valid @RequestBody ArchiveRequest request) {
        return noteService.setArchived(userId, id, request.archived());
    }

    @Operation(summary = "Move a note to the trash",
            description = "The note can be restored from the trash; it is deleted for good after 30 days.")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> moveToTrash(@CurrentUserId UUID userId, @PathVariable UUID id) {
        noteService.moveToTrash(userId, id);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/trash")
    public PageResponse<NoteResponse> listTrash(
            @CurrentUserId UUID userId,
            @ParameterObject @PageableDefault(size = 20, sort = "deletedAt", direction = Sort.Direction.DESC)
            Pageable pageable) {
        return noteService.listTrash(userId, pageable);
    }

    @PostMapping("/trash/{id}/restore")
    public NoteResponse restore(@CurrentUserId UUID userId, @PathVariable UUID id) {
        return noteService.restore(userId, id);
    }

    @Operation(summary = "Delete a note in the trash for good")
    @DeleteMapping("/trash/{id}")
    public ResponseEntity<Void> deletePermanently(@CurrentUserId UUID userId, @PathVariable UUID id) {
        noteService.deletePermanently(userId, id);
        return ResponseEntity.noContent().build();
    }

    @Operation(summary = "Let an idea incubate for three days",
            description = "Adds the first AI layer (problem & audience) under a --- line right away; the next two "
                    + "(challenges, first 3 steps) follow a day apart. Counts as one AI request now and one per "
                    + "later layer. 409 when the note is already incubating or was incubated, or 5 notes already are.")
    @PostMapping("/{id}/incubation")
    public NoteResponse startIncubation(@CurrentUserId UUID userId, @PathVariable UUID id) {
        return incubation.start(userId, id);
    }

    @Operation(summary = "Stop incubating; the layers added so far stay")
    @DeleteMapping("/{id}/incubation")
    public NoteResponse stopIncubation(@CurrentUserId UUID userId, @PathVariable UUID id) {
        return incubation.stop(userId, id);
    }

    @Operation(summary = "Empty the trash")
    @DeleteMapping("/trash")
    public ResponseEntity<Void> emptyTrash(@CurrentUserId UUID userId) {
        noteService.emptyTrash(userId);
        return ResponseEntity.noContent().build();
    }
}
