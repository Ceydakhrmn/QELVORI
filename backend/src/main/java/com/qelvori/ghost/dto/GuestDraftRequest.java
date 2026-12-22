package com.qelvori.ghost.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.List;

/** A guest's ghost note, kept on the device, with the answers and the notes it was inferred from. */
public record GuestDraftRequest(
        @NotBlank(message = "folderName is required")
        @Size(max = 100, message = "folderName must be at most {max} characters") String folderName,
        @NotBlank(message = "topic is required")
        @Size(max = 100, message = "topic must be at most {max} characters") String topic,
        @Size(max = 500, message = "reason must be at most {max} characters") String reason,
        @Size(max = 3, message = "at most {max} questions")
        List<@Size(max = 300, message = "a question must be at most {max} characters") String> questions,
        @Size(max = 3, message = "at most {max} answers")
        List<@Size(max = 2000, message = "an answer must be at most {max} characters") String> answers,
        @Size(max = 3, message = "at most {max} notes") List<@Valid GuestNoteText> notes) {
}
