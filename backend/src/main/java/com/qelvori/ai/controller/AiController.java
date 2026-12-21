package com.qelvori.ai.controller;

import com.qelvori.ai.assistant.AskRequest;
import com.qelvori.ai.assistant.AskResponse;
import com.qelvori.ai.assistant.KnowledgeAssistant;
import com.qelvori.ai.cv.CvTailorResponse;
import com.qelvori.ai.cv.CvTailorService;
import com.qelvori.ai.debate.DebateAskRequest;
import com.qelvori.ai.debate.DebateAskResponse;
import com.qelvori.ai.debate.DebateRequest;
import com.qelvori.ai.debate.DebateResponse;
import com.qelvori.ai.debate.DebateService;
import com.qelvori.ai.incubation.IncubationService;
import com.qelvori.ai.inversion.InversionService;
import com.qelvori.ai.inversion.InvertRequest;
import com.qelvori.ai.inversion.InvertResponse;
import com.qelvori.ai.dto.AiRequest;
import com.qelvori.ai.stresstest.StressJudgeRequest;
import com.qelvori.ai.stresstest.StressJudgeResponse;
import com.qelvori.ai.stresstest.StressTestRequest;
import com.qelvori.ai.stresstest.StressTestResponse;
import com.qelvori.ai.stresstest.StressTestService;
import com.qelvori.ai.dto.AiResponse;
import com.qelvori.ai.dto.AiUsageResponse;
import com.qelvori.ai.service.AiService;
import com.qelvori.note.dto.NoteResponse;
import com.qelvori.security.JwtService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/ai")
public class AiController {

    private final AiService aiService;
    private final KnowledgeAssistant assistant;
    private final DebateService debateService;
    private final IncubationService incubation;
    private final InversionService inversion;
    private final CvTailorService cvTailor;
    private final StressTestService stressTest;

    public AiController(AiService aiService, KnowledgeAssistant assistant, DebateService debateService,
            IncubationService incubation, InversionService inversion, CvTailorService cvTailor,
            StressTestService stressTest) {
        this.aiService = aiService;
        this.assistant = assistant;
        this.debateService = debateService;
        this.incubation = incubation;
        this.inversion = inversion;
        this.cvTailor = cvTailor;
        this.stressTest = stressTest;
    }

    @Operation(summary = "Run an AI operation on selected text or a note",
            description = "Returns the result only; the note is never changed. The client shows it as a preview "
                    + "and the user decides whether to insert, replace, copy or discard it.")
    @PostMapping("/execute")
    public AiResponse execute(@AuthenticationPrincipal Jwt principal, @Valid @RequestBody AiRequest request) {
        UUID id = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal) ? aiService.executeForGuest(id, request) : aiService.execute(id, request);
    }

    @Operation(summary = "Ask the assistant",
            description = "MY_KNOWLEDGE (default) answers only from the user's own notes and lists the notes it "
                    + "used as sources; GENERAL answers without the notes. When no note matches, the answer says "
                    + "so and no AI request is made or counted.")
    @PostMapping("/ask")
    public AskResponse ask(@AuthenticationPrincipal Jwt principal, @Valid @RequestBody AskRequest request) {
        UUID id = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal) ? assistant.askForGuest(id, request) : assistant.ask(id, request);
    }

    @Operation(summary = "Idea Arena: let two notes debate",
            description = "For each note, signed-in users send its id (noteAId, noteBId: their own notes) or "
                    + "its title and text (noteA, noteB) when it is not saved on the server; guests always send "
                    + "the text. Returns the core conflict, at least 4 rounds (each with the weakness it exposed), "
                    + "Vori's verdict, 3 suggested follow-up questions and a synthesis in Markdown. Nothing is "
                    + "saved. Counts as one AI request.")
    @PostMapping("/notes/debate")
    public DebateResponse debate(@AuthenticationPrincipal Jwt principal, @Valid @RequestBody DebateRequest request) {
        UUID id = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal)
                ? debateService.debateForGuest(id, request)
                : debateService.debate(id, request);
    }

    @Operation(summary = "Idea Arena: step in with a question",
            description = "Can be asked at any moment of the debate. Send both notes' title and text, the debate "
                    + "so far in history (earlier answers included), the current synthesis (optional) and the "
                    + "question. Note A defends itself, note B answers it, Vori says which side answered clearly "
                    + "and which dodged, and the synthesis comes back with the new insight. Nothing is saved. "
                    + "Counts as one AI request.")
    @PostMapping("/notes/debate/ask")
    public DebateAskResponse askDebate(@AuthenticationPrincipal Jwt principal,
            @Valid @RequestBody DebateAskRequest request) {
        UUID id = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal) ? debateService.askForGuest(id, request) : debateService.ask(id, request);
    }

    @Operation(summary = "Idea incubator: add the next layer if it is due",
            description = "The app calls this after it opens, so layers due while the server was off are not "
                    + "lost. Adds the next layer when it is due and the note was not edited in the last 15 minutes; "
                    + "otherwise returns the note unchanged, with nextIncubationAt saying when to ask again.")
    @PostMapping("/notes/{id}/incubate-step")
    public NoteResponse incubateStep(@AuthenticationPrincipal Jwt principal, @PathVariable UUID id) {
        return incubation.step(UUID.fromString(principal.getSubject()), id);
    }

    @Operation(summary = "CV Tailor: tune a CV to a job posting with surgical edits",
            description = "multipart/form-data. The job posting comes as jobPostingText and/or jobPostingImage "
                    + "(a PNG, JPEG or WebP screenshot or photo; at least one of them). The CV comes as cvMarkdown, "
                    + "cvFile (PDF, DOCX or Markdown, turned into Markdown) or cvNoteId (signed-in users' own "
                    + "note). Returns the role and keywords, the keyword match score before and after, the "
                    + "keywords still missing, the suggested edits (each with its exact original text, its "
                    + "place in originalCvMarkdown, the new text and the reason) and the CV with every edit "
                    + "applied. Suggestions whose original text is not in the CV are dropped. Nothing is "
                    + "saved. Counts as one AI request.")
    @PostMapping(value = "/cv/tailor", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public CvTailorResponse tailorCv(@AuthenticationPrincipal Jwt principal,
            @RequestParam(required = false) String jobPostingText,
            @RequestPart(required = false) MultipartFile jobPostingImage,
            @RequestParam(required = false) String cvMarkdown,
            @RequestParam(required = false) UUID cvNoteId,
            @RequestPart(required = false) MultipartFile cvFile) {
        UUID id = UUID.fromString(principal.getSubject());
        CvTailorService.Input input = new CvTailorService.Input(jobPostingText, jobPostingImage, cvMarkdown,
                cvNoteId, cvFile);
        return JwtService.isGuest(principal) ? cvTailor.tailorForGuest(id, input) : cvTailor.tailor(id, input);
    }

    @Operation(summary = "Opposite Universe: invert a note's logical polarity",
            description = "Flips every assumption, thesis and cause and effect of the note without summarizing "
                    + "or softening it: a plan becomes the post-mortem of its failure, a one-sided argument the "
                    + "other side's strongest defense. Signed-in users invert their own note by id (the body may "
                    + "be left out); guests send the note's title and text in the body. Returns Markdown starting "
                    + "with a \"# \" title line. Nothing is saved. Counts as one AI request.")
    @PostMapping("/notes/{id}/invert")
    public InvertResponse invert(@AuthenticationPrincipal Jwt principal, @PathVariable UUID id,
            @Valid @RequestBody(required = false) InvertRequest request) {
        UUID userId = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal)
                ? inversion.invertForGuest(userId, request)
                : inversion.invert(userId, id);
    }

    @Operation(summary = "Stress Test: let a demanding persona critique a note",
            description = "persona is tough_investor, picky_customer or senior_architect. Signed-in users "
                    + "critique their own note by id; guests send the note's title and text. Returns 3 to 6 "
                    + "critiques, each with the passage it is about exactly as the note writes it (quote) and "
                    + "its place in the note's text [start, end); critiques whose passage is not in the note "
                    + "are dropped. score starts at 0. Nothing is saved. Counts as one AI request.")
    @PostMapping("/notes/{id}/stress-test")
    public StressTestResponse stressTest(@AuthenticationPrincipal Jwt principal, @PathVariable UUID id,
            @Valid @RequestBody StressTestRequest request) {
        UUID userId = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal)
                ? stressTest.critiqueForGuest(userId, request)
                : stressTest.critique(userId, id, request);
    }

    @Operation(summary = "Stress Test: judge the answers to the critiques",
            description = "Send the critiques and the answers by critique id. Each critique gets a verdict: "
                    + "resolved, partly or open (an unanswered one is open). score is worked out on the server "
                    + "from the verdicts: resolved counts 1, partly 0.5, open 0, as a share of 100. Nothing is "
                    + "saved. Counts as one AI request; at least one answer is required.")
    @PostMapping("/notes/{id}/stress-test/judge")
    public StressJudgeResponse judgeStressTest(@AuthenticationPrincipal Jwt principal, @PathVariable UUID id,
            @Valid @RequestBody StressJudgeRequest request) {
        UUID userId = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal)
                ? stressTest.judgeForGuest(userId, request)
                : stressTest.judge(userId, id, request);
    }

    @Operation(summary = "Today's AI usage and limit for the current user or guest")
    @GetMapping("/usage")
    public AiUsageResponse usage(@AuthenticationPrincipal Jwt principal) {
        UUID id = UUID.fromString(principal.getSubject());
        return JwtService.isGuest(principal) ? aiService.guestUsage(id) : aiService.usage(id);
    }
}
