package com.qelvori.ghost.controller;

import com.qelvori.ai.exception.InvalidAiRequestException;
import com.qelvori.ghost.dto.GhostDraftRequest;
import com.qelvori.ghost.dto.GhostDraftResponse;
import com.qelvori.ghost.dto.GhostListResponse;
import com.qelvori.ghost.dto.GuestDraftRequest;
import com.qelvori.ghost.dto.GuestGapRequest;
import com.qelvori.ghost.service.GhostService;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.security.CurrentUserId;
import com.qelvori.security.JwtService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/** Ghost notes: the topics a folder's notes never cover. */
@RestController
public class GhostController {

    private final GhostService ghosts;

    public GhostController(GhostService ghosts) {
        this.ghosts = ghosts;
    }

    @Operation(summary = "Ghost notes: the folder's open ghost notes",
            description = "No AI request. scannedAt is null when the folder was never scanned; changedSinceScan "
                    + "says its notes were added, edited, moved or deleted since the last scan.")
    @GetMapping("/api/v1/folders/{id}/ghosts")
    public GhostListResponse list(@CurrentUserId UUID userId, @PathVariable UUID id) {
        return ghosts.list(userId, id);
    }

    @Operation(summary = "Ghost notes: scan a folder for missing topics",
            description = "Needs at least two notes with text in the folder. Returns up to 5 ghosts, each with "
                    + "a topic, a reason, 3 starting questions and the notes it was inferred from; they replace "
                    + "the folder's open ghosts. Gaps that point at no note of the folder, whose topic a note's "
                    + "title already covers, or that repeat a dismissed topic (case, accents, punctuation and "
                    + "plural endings ignored) are dropped. Counts as one AI request.")
    @PostMapping("/api/v1/ai/folders/{id}/gaps")
    public GhostListResponse scan(@CurrentUserId UUID userId, @PathVariable UUID id) {
        return ghosts.scan(userId, id);
    }

    @Operation(summary = "Ghost notes: write a draft note for a ghost",
            description = "Send the answers to the ghost's 3 questions (any may be empty). Creates the draft "
                    + "as a new note in the ghost's folder, marks the ghost filled and returns the note. "
                    + "Counts as one AI request.")
    @PostMapping("/api/v1/ai/ghosts/{id}/draft")
    public ResponseEntity<NoteResponse> draft(@CurrentUserId UUID userId, @PathVariable UUID id,
            @Valid @RequestBody(required = false) GhostDraftRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ghosts.draft(userId, id, request));
    }

    @Operation(summary = "Ghost notes: dismiss a ghost (not relevant)",
            description = "The ghost leaves the folder and its topic is not suggested for the folder again.")
    @DeleteMapping("/api/v1/folders/{folderId}/ghosts/{id}")
    public ResponseEntity<Void> dismiss(@CurrentUserId UUID userId, @PathVariable UUID folderId,
            @PathVariable UUID id) {
        ghosts.dismiss(userId, folderId, id);
        return ResponseEntity.noContent().build();
    }

    @Operation(summary = "Ghost notes for guests: scan a folder sent from the device",
            description = "A guest's notes are only on the device, so the folder's name, its notes (id, title, "
                    + "content) and the dismissed topics are sent. Same rules as the scan; nothing is stored and "
                    + "basedOn uses the device's note ids. Uses one of the guest's daily AI requests.")
    @PostMapping("/api/v1/ai/folders/gaps")
    public GhostListResponse scanForGuest(@AuthenticationPrincipal Jwt principal,
            @Valid @RequestBody GuestGapRequest request) {
        return ghosts.scanForGuest(guestId(principal), request);
    }

    @Operation(summary = "Ghost notes for guests: write a draft from a ghost kept on the device",
            description = "Returns the draft's title and Markdown text; the app saves it as a note on the "
                    + "device. Uses one of the guest's daily AI requests.")
    @PostMapping("/api/v1/ai/ghosts/draft")
    public GhostDraftResponse draftForGuest(@AuthenticationPrincipal Jwt principal,
            @Valid @RequestBody GuestDraftRequest request) {
        return ghosts.draftForGuest(guestId(principal), request);
    }

    /** Signed-in users' notes and ghosts are on the server, so they use the endpoints with ids. */
    private static UUID guestId(Jwt principal) {
        if (!JwtService.isGuest(principal)) {
            throw new InvalidAiRequestException("Signed-in users scan a folder and draft a ghost note by its id.");
        }
        return UUID.fromString(principal.getSubject());
    }
}
