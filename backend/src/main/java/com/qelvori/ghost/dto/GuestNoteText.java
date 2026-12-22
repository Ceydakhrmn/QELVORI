package com.qelvori.ghost.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** One of a guest's notes, sent with its id on the device, since it is not on the server. */
public record GuestNoteText(
        @NotBlank(message = "note id is required") @Size(max = 64) String id,
        @Size(max = 255, message = "title must be at most {max} characters") String title,
        @Size(max = 100000, message = "content must be at most {max} characters") String content) {
}
