package com.qelvori.ghost.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

/** A guest's folder: its name, its notes and the topics the guest dismissed before. */
public record GuestGapRequest(
        @NotBlank(message = "folderName is required")
        @Size(max = 100, message = "folderName must be at most {max} characters") String folderName,
        @NotNull(message = "notes are required")
        @Size(max = 200, message = "at most {max} notes") List<@Valid GuestNoteText> notes,
        @Size(max = 50, message = "at most {max} dismissed topics")
        List<@Size(max = 100, message = "a topic must be at most {max} characters") String> dismissedTopics) {
}
