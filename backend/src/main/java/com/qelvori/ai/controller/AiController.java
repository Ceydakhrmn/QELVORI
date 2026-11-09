package com.qelvori.ai.controller;

import com.qelvori.ai.dto.AiRequest;
import com.qelvori.ai.dto.AiResponse;
import com.qelvori.ai.dto.AiUsageResponse;
import com.qelvori.ai.service.AiService;
import com.qelvori.security.CurrentUserId;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/ai")
public class AiController {

    private final AiService aiService;

    public AiController(AiService aiService) {
        this.aiService = aiService;
    }

    @Operation(summary = "Run an AI operation on selected text or a note",
            description = "Returns the result only; the note is never changed. The client shows it as a preview "
                    + "and the user decides whether to insert, replace, copy or discard it.")
    @PostMapping("/execute")
    public AiResponse execute(@CurrentUserId UUID userId, @Valid @RequestBody AiRequest request) {
        return aiService.execute(userId, request);
    }

    @Operation(summary = "Today's AI usage and limit for the current user")
    @GetMapping("/usage")
    public AiUsageResponse usage(@CurrentUserId UUID userId) {
        return aiService.usage(userId);
    }
}
