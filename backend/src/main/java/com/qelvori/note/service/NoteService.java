package com.qelvori.note.service;

import com.qelvori.common.exception.InvalidSortPropertyException;
import com.qelvori.folder.service.FolderService;
import com.qelvori.note.dto.NoteRequest;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.note.dto.PageResponse;
import com.qelvori.note.entity.Note;
import com.qelvori.note.exception.NoteNotFoundException;
import com.qelvori.note.repository.NoteRepository;
import com.qelvori.tag.service.TagService;
import java.time.Clock;
import java.time.Instant;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Active notes are those not in the trash. Editing, favoriting and archiving only work on active
 * notes; a trashed note must be restored first.
 */
@Service
@Transactional(readOnly = true)
public class NoteService {

    private static final Set<String> SORTABLE = Set.of("title", "createdAt", "updatedAt");
    private static final Set<String> TRASH_SORTABLE = Set.of("title", "createdAt", "updatedAt", "deletedAt");

    private final NoteRepository noteRepository;
    private final FolderService folderService;
    private final TagService tagService;
    private final Clock clock;

    public NoteService(NoteRepository noteRepository, FolderService folderService, TagService tagService,
            Clock clock) {
        this.noteRepository = noteRepository;
        this.folderService = folderService;
        this.tagService = tagService;
        this.clock = clock;
    }

    @Transactional
    public NoteResponse create(UUID userId, NoteRequest request) {
        Note note = new Note(userId, request.title().strip(), request.content());
        organize(userId, note, request);
        NoteResponse created = save(note);
        if (request.createdAt() == null) {
            return created;
        }
        Instant now = clock.instant();
        Instant createdAt = earliest(request.createdAt(), now);
        Instant updatedAt = request.updatedAt() == null || request.updatedAt().isBefore(createdAt)
                ? createdAt
                : earliest(request.updatedAt(), now);
        noteRepository.backdate(created.id(), createdAt, updatedAt);
        return get(userId, created.id());
    }

    private static Instant earliest(Instant a, Instant b) {
        return a.isBefore(b) ? a : b;
    }

    public PageResponse<NoteResponse> list(UUID userId, NoteFilter filter, Pageable pageable) {
        requireSortable(pageable, SORTABLE);
        return PageResponse.from(
                noteRepository.findActive(userId, filter.archived(), filter.favorite(), filter.folderId(),
                        filter.tagId(), pageable),
                NoteResponse::from);
    }

    public NoteResponse get(UUID userId, UUID id) {
        return NoteResponse.from(findActiveNote(userId, id));
    }

    @Transactional
    public NoteResponse update(UUID userId, UUID id, NoteRequest request) {
        Note note = findActiveNote(userId, id);
        note.update(request.title().strip(), request.content());
        organize(userId, note, request);
        return save(note);
    }

    @Transactional
    public NoteResponse setFavorite(UUID userId, UUID id, boolean favorite) {
        Note note = findActiveNote(userId, id);
        note.setFavorite(favorite);
        return save(note);
    }

    @Transactional
    public NoteResponse setArchived(UUID userId, UUID id, boolean archived) {
        Note note = findActiveNote(userId, id);
        note.setArchived(archived);
        return save(note);
    }

    @Transactional
    public void moveToTrash(UUID userId, UUID id) {
        Note note = findActiveNote(userId, id);
        note.moveToTrash(clock.instant());
        save(note);
    }

    public PageResponse<NoteResponse> listTrash(UUID userId, Pageable pageable) {
        requireSortable(pageable, TRASH_SORTABLE);
        return PageResponse.from(
                noteRepository.findAllByUserIdAndDeletedAtIsNotNull(userId, pageable), NoteResponse::from);
    }

    @Transactional
    public NoteResponse restore(UUID userId, UUID id) {
        Note note = findTrashedNote(userId, id);
        note.restoreFromTrash();
        return save(note);
    }

    /** Only notes already in the trash can be deleted for good. */
    @Transactional
    public void deletePermanently(UUID userId, UUID id) {
        noteRepository.delete(findTrashedNote(userId, id));
    }

    @Transactional
    public void emptyTrash(UUID userId) {
        noteRepository.deleteTrashed(userId);
    }

    /** Folder and tags must belong to the same user; otherwise they are reported as not found. */
    private void organize(UUID userId, Note note, NoteRequest request) {
        if (request.folderId() != null) {
            folderService.requireOwned(userId, request.folderId());
        }
        note.organize(request.folderId(), tagService.findOwned(userId, request.tagIdsOrEmpty()));
    }

    private static void requireSortable(Pageable pageable, Set<String> allowed) {
        pageable.getSort().stream()
                .filter(order -> !allowed.contains(order.getProperty()))
                .findFirst()
                .ifPresent(order -> {
                    throw new InvalidSortPropertyException(order.getProperty());
                });
    }

    // flush so updatedAt reflects this change in the response
    private NoteResponse save(Note note) {
        return NoteResponse.from(noteRepository.saveAndFlush(note));
    }

    /** Another user's note is reported as not found, so its existence is not revealed. */
    private Note findActiveNote(UUID userId, UUID id) {
        return noteRepository.findByIdAndUserIdAndDeletedAtIsNull(id, userId)
                .orElseThrow(() -> new NoteNotFoundException(id));
    }

    private Note findTrashedNote(UUID userId, UUID id) {
        return noteRepository.findByIdAndUserIdAndDeletedAtIsNotNull(id, userId)
                .orElseThrow(() -> new NoteNotFoundException(id));
    }
}
