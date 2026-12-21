package com.qelvori.ai.stresstest;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.Map;

/**
 * The critiques the user answered and the answers, keyed by critique id. A guest may also send the
 * note's title and text so the judge sees the whole note; a signed-in user's note is read by its id.
 */
public record StressJudgeRequest(
        @NotBlank(message = "persona is required")
        @Pattern(regexp = Persona.PATTERN, message = Persona.MESSAGE) String persona,
        @Size(max = 255, message = "title must be at most {max} characters") String title,
        @Size(max = 100000, message = "content must be at most {max} characters") String content,
        @NotEmpty(message = "critiques are required")
        @Size(max = StressTestService.MAX_CRITIQUES, message = "at most {max} critiques")
        List<@Valid Critique> critiques,
        Map<String, @Size(max = 4000, message = "an answer must be at most {max} characters") String> answers) {

    public record Critique(
            @NotBlank(message = "critique id is required") @Size(max = 20) String id,
            @Size(max = 1000, message = "quote must be at most {max} characters") String quote,
            @NotBlank(message = "critique comment is required")
            @Size(max = 1000, message = "comment must be at most {max} characters") String comment) {
    }
}
