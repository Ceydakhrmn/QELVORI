package com.qelvori.ghost.dto;

import jakarta.validation.constraints.Size;
import java.util.List;

/** The answers to the ghost's three questions, in order; any of them may be empty. */
public record GhostDraftRequest(
        @Size(max = 3, message = "at most {max} answers")
        List<@Size(max = 2000, message = "an answer must be at most {max} characters") String> answers) {
}
