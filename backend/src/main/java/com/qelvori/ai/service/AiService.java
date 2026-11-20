package com.qelvori.ai.service;

import com.qelvori.ai.config.AiProperties;
import com.qelvori.ai.dto.AiOperation;
import com.qelvori.ai.dto.AiRequest;
import com.qelvori.ai.dto.AiResponse;
import com.qelvori.ai.dto.AiScope;
import com.qelvori.ai.dto.AiUsageResponse;
import com.qelvori.ai.exception.InvalidAiRequestException;
import com.qelvori.ai.prompt.PromptBuilder;
import com.qelvori.ai.provider.AiClient;
import com.qelvori.ai.provider.AiCompletion;
import com.qelvori.ai.provider.AiPrompt;
import com.qelvori.ai.usage.AiUsageService;
import com.qelvori.guest.service.GuestService;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.note.service.NoteService;
import java.util.UUID;
import org.springframework.stereotype.Service;

/**
 * Runs an AI operation on the selected text or the current note and returns the result. It never
 * changes the note: the user decides in the client whether to insert, replace or discard it.
 */
@Service
public class AiService {

    private final AiClient aiClient;
    private final PromptBuilder promptBuilder;
    private final AiUsageService usageService;
    private final NoteService noteService;
    private final AiProperties properties;
    private final GuestService guestService;

    public AiService(AiClient aiClient, PromptBuilder promptBuilder, AiUsageService usageService,
            NoteService noteService, AiProperties properties, GuestService guestService) {
        this.aiClient = aiClient;
        this.promptBuilder = promptBuilder;
        this.usageService = usageService;
        this.noteService = noteService;
        this.properties = properties;
        this.guestService = guestService;
    }

    public AiResponse execute(UUID userId, AiRequest request) {
        if (request.operation() == AiOperation.ASK && isBlank(request.question())) {
            throw new InvalidAiRequestException("question is required for ASK.");
        }
        // only the user's own, non-trashed notes can be used (otherwise 404)
        NoteResponse note = request.noteId() == null ? null : noteService.get(userId, request.noteId());
        String text = switch (request.scope()) {
            case SELECTED_TEXT -> {
                if (isBlank(request.selectedText())) {
                    throw new InvalidAiRequestException("selectedText is required for SELECTED_TEXT.");
                }
                yield request.selectedText();
            }
            case CURRENT_NOTE -> {
                if (note == null) {
                    throw new InvalidAiRequestException("noteId is required for CURRENT_NOTE.");
                }
                if (isBlank(note.content())) {
                    throw new InvalidAiRequestException("The note is empty.");
                }
                yield note.content();
            }
            case MY_KNOWLEDGE, GENERAL ->
                    throw new InvalidAiRequestException("Use /api/v1/ai/ask to ask the assistant.");
        };
        if (text.length() > properties.maxInputChars()) {
            throw new InvalidAiRequestException(
                    "The text is too long for AI (at most " + properties.maxInputChars() + " characters).");
        }
        usageService.requireWithinLimits(userId);

        AiPrompt prompt = promptBuilder.build(request.operation(), text, note == null ? null : note.title(),
                request.question(), request.instruction(), properties.maxOutputTokens());
        AiCompletion completion = aiClient.complete(prompt);
        usageService.record(userId, request.scope(), request.operation(), completion);
        return new AiResponse(completion.content(), request.scope(), request.operation(), completion.provider(),
                completion.model());
    }

    /**
     * The same operations for a guest, who has no notes on the server: the app sends the text itself
     * (SELECTED_TEXT) and the guest's small daily quota is used.
     */
    public AiResponse executeForGuest(UUID guestId, AiRequest request) {
        if (request.scope() != AiScope.SELECTED_TEXT || request.noteId() != null) {
            throw new InvalidAiRequestException("As a guest, send the text itself (SELECTED_TEXT).");
        }
        if (request.operation() == AiOperation.ASK && isBlank(request.question())) {
            throw new InvalidAiRequestException("question is required for ASK.");
        }
        String text = request.selectedText();
        if (isBlank(text)) {
            throw new InvalidAiRequestException("selectedText is required for SELECTED_TEXT.");
        }
        if (text.length() > properties.maxInputChars()) {
            throw new InvalidAiRequestException(
                    "The text is too long for AI (at most " + properties.maxInputChars() + " characters).");
        }
        AiPrompt prompt = promptBuilder.build(request.operation(), text, null, request.question(),
                request.instruction(), properties.maxOutputTokens());
        AiCompletion completion = guestService.withAiRequest(guestId, () -> aiClient.complete(prompt));
        return new AiResponse(completion.content(), request.scope(), request.operation(), completion.provider(),
                completion.model());
    }

    public AiUsageResponse guestUsage(UUID guestId) {
        int used = guestService.aiUsedToday(guestId);
        int limit = GuestService.DAILY_AI_LIMIT;
        return new AiUsageResponse(aiClient.isAvailable(), used, limit, Math.max(0, limit - used));
    }

    public AiUsageResponse usage(UUID userId) {
        int used = usageService.usedToday(userId);
        int limit = usageService.dailyLimit();
        return new AiUsageResponse(aiClient.isAvailable(), used, limit, Math.max(0, limit - used));
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
