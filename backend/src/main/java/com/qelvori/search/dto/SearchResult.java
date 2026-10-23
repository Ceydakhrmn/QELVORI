package com.qelvori.search.dto;

import com.qelvori.note.entity.Note;
import com.qelvori.tag.dto.TagResponse;
import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

/**
 * A matching note without its full content. {@code snippet} is plain text taken from the note, with
 * the matched words wrapped in {@code <mark>} and {@code </mark>}; it is not HTML-escaped.
 */
public record SearchResult(
        UUID id,
        String title,
        String snippet,
        UUID folderId,
        List<TagResponse> tags,
        boolean favorite,
        boolean archived,
        Instant updatedAt) {

    public static SearchResult from(Note note, String snippet) {
        return new SearchResult(
                note.getId(),
                note.getTitle(),
                snippet,
                note.getFolderId(),
                note.getTags().stream()
                        .map(TagResponse::from)
                        .sorted(Comparator.comparing(TagResponse::name, String.CASE_INSENSITIVE_ORDER))
                        .toList(),
                note.isFavorite(),
                note.isArchived(),
                note.getUpdatedAt());
    }
}
