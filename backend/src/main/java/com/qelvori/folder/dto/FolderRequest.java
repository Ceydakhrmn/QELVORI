package com.qelvori.folder.dto;

import com.qelvori.folder.entity.Folder;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record FolderRequest(
        @NotBlank(message = "Name must not be blank")
        @Size(max = Folder.NAME_MAX_LENGTH, message = "Name must be at most {max} characters")
        String name,
        @Pattern(regexp = "^#[0-9A-Fa-f]{6}$", message = "Color must be a hex value like #4F46E5")
        String color) {
}
