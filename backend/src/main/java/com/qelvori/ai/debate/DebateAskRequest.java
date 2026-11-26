package com.qelvori.ai.debate;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.List;

/**
 * A question to the debate after it ended. The app sends the two notes' text and the rounds so far
 * (earlier answers included), so nothing has to be kept on the server.
 */
public record DebateAskRequest(
        @Size(max = 255, message = "noteATitle must be at most {max} characters") String noteATitle,
        @NotBlank(message = "noteAContent must not be blank")
        @Size(max = 100000, message = "noteAContent must be at most {max} characters") String noteAContent,
        @Size(max = 255, message = "noteBTitle must be at most {max} characters") String noteBTitle,
        @NotBlank(message = "noteBContent must not be blank")
        @Size(max = 100000, message = "noteBContent must be at most {max} characters") String noteBContent,
        @Size(max = 40, message = "previousRounds can hold at most {max} rounds") List<@Valid PreviousRound> previousRounds,
        @Size(max = 20000, message = "currentSynthesizedMarkdown must be at most {max} characters")
        String currentSynthesizedMarkdown,
        @NotBlank(message = "userQuestion must not be blank")
        @Size(max = 500, message = "userQuestion must be at most {max} characters") String userQuestion) {

    /** A round as the app shows it; only the speaker and the argument are required. */
    public record PreviousRound(
            @Size(max = 200, message = "roundTitle must be at most {max} characters") String roundTitle,
            @NotBlank(message = "speaker must not be blank") String speaker,
            @NotBlank(message = "argument must not be blank")
            @Size(max = 4000, message = "argument must be at most {max} characters") String argument,
            @Size(max = 2000, message = "weaknessExposed must be at most {max} characters") String weaknessExposed) {
    }
}
