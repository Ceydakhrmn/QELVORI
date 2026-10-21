package com.qelvori.folder.dto;

import com.qelvori.folder.entity.Folder;
import java.time.Instant;
import java.util.UUID;

public record FolderResponse(UUID id, String name, String color, Instant createdAt, Instant updatedAt) {

    public static FolderResponse from(Folder folder) {
        return new FolderResponse(
                folder.getId(), folder.getName(), folder.getColor(), folder.getCreatedAt(), folder.getUpdatedAt());
    }
}
