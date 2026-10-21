package com.qelvori.folder.controller;

import com.qelvori.folder.dto.FolderRequest;
import com.qelvori.folder.dto.FolderResponse;
import com.qelvori.folder.service.FolderService;
import com.qelvori.security.CurrentUserId;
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
@RequestMapping("/api/v1/folders")
public class FolderController {

    private final FolderService folderService;

    public FolderController(FolderService folderService) {
        this.folderService = folderService;
    }

    @GetMapping
    public List<FolderResponse> list(@CurrentUserId UUID userId) {
        return folderService.list(userId);
    }

    @PostMapping
    public ResponseEntity<FolderResponse> create(
            @CurrentUserId UUID userId, @Valid @RequestBody FolderRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(folderService.create(userId, request));
    }

    @PutMapping("/{id}")
    public FolderResponse update(
            @CurrentUserId UUID userId, @PathVariable UUID id, @Valid @RequestBody FolderRequest request) {
        return folderService.update(userId, id, request);
    }

    @Operation(summary = "Delete a folder", description = "Notes in the folder are kept and end up without a folder.")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@CurrentUserId UUID userId, @PathVariable UUID id) {
        folderService.delete(userId, id);
        return ResponseEntity.noContent().build();
    }
}
