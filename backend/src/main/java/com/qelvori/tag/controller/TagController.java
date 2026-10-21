package com.qelvori.tag.controller;

import com.qelvori.security.CurrentUserId;
import com.qelvori.tag.dto.TagRequest;
import com.qelvori.tag.dto.TagResponse;
import com.qelvori.tag.service.TagService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/tags")
public class TagController {

    private final TagService tagService;

    public TagController(TagService tagService) {
        this.tagService = tagService;
    }

    @GetMapping
    public List<TagResponse> list(@CurrentUserId UUID userId) {
        return tagService.list(userId);
    }

    @PostMapping
    public ResponseEntity<TagResponse> create(@CurrentUserId UUID userId, @Valid @RequestBody TagRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(tagService.create(userId, request));
    }

    @PutMapping("/{id}")
    public TagResponse rename(
            @CurrentUserId UUID userId, @PathVariable UUID id, @Valid @RequestBody TagRequest request) {
        return tagService.rename(userId, id, request);
    }

    @Operation(summary = "Delete a tag", description = "The tag is removed from all notes; the notes are kept.")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@CurrentUserId UUID userId, @PathVariable UUID id) {
        tagService.delete(userId, id);
        return ResponseEntity.noContent().build();
    }
}
