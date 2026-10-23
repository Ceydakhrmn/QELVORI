package com.qelvori.search.controller;

import com.qelvori.note.dto.PageResponse;
import com.qelvori.search.dto.SearchResult;
import com.qelvori.search.service.SearchService;
import com.qelvori.security.CurrentUserId;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.UUID;
import org.springframework.data.domain.PageRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/search")
public class SearchController {

    private final SearchService searchService;

    public SearchController(SearchService searchService) {
        this.searchService = searchService;
    }

    @Operation(summary = "Search notes",
            description = "Searches titles and content of notes that are not in the trash, best matches first. "
                    + "Case and accents are ignored, and words may be typed partially.")
    @GetMapping
    public PageResponse<SearchResult> search(
            @CurrentUserId UUID userId,
            @Parameter(description = "words to search for, e.g. \"redis cache\"")
            @RequestParam @NotBlank(message = "q must not be blank") @Size(max = 200) String q,
            @RequestParam(required = false) UUID folderId,
            @RequestParam(required = false) UUID tagId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return searchService.search(userId, q, folderId, tagId, PageRequest.of(page, size));
    }
}
