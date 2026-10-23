package com.qelvori.search.service;

import com.qelvori.note.dto.PageResponse;
import com.qelvori.note.entity.Note;
import com.qelvori.note.repository.NoteRepository;
import com.qelvori.search.dto.SearchResult;
import com.qelvori.search.repository.SearchRepository;
import com.qelvori.search.repository.SearchRow;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class SearchService {

    private static final Pattern WORD = Pattern.compile("[\\p{L}\\p{N}]+");
    private static final int MAX_WORDS = 10;

    private final SearchRepository searchRepository;
    private final NoteRepository noteRepository;

    public SearchService(SearchRepository searchRepository, NoteRepository noteRepository) {
        this.searchRepository = searchRepository;
        this.noteRepository = noteRepository;
    }

    /** Every word must match; the last characters of a word may be missing ("red" finds "Redis"). */
    public PageResponse<SearchResult> search(UUID userId, String query, UUID folderId, UUID tagId,
            Pageable pageable) {
        String tsQuery = toTsQuery(query);
        if (tsQuery.isEmpty()) {
            return PageResponse.from(Page.empty(pageable), Function.identity());
        }
        Page<SearchRow> rows = searchRepository.search(userId, tsQuery, folderId, tagId, pageable);
        Map<UUID, Note> notes = noteRepository.findAllById(rows.map(SearchRow::getId).getContent()).stream()
                .collect(Collectors.toMap(Note::getId, Function.identity()));
        List<SearchResult> results = new ArrayList<>();
        for (SearchRow row : rows) {
            Note note = notes.get(row.getId());
            if (note != null) {
                results.add(SearchResult.from(note, row.getSnippet()));
            }
        }
        return PageResponse.from(new PageImpl<>(results, pageable, rows.getTotalElements()), Function.identity());
    }

    /**
     * Turns free text into a tsquery such as {@code redis:* & cache:*}. Only letters and digits are kept,
     * so user input can never produce invalid tsquery syntax.
     */
    static String toTsQuery(String query) {
        List<String> words = new ArrayList<>();
        Matcher matcher = WORD.matcher(query == null ? "" : query);
        while (matcher.find() && words.size() < MAX_WORDS) {
            words.add(matcher.group() + ":*");
        }
        return String.join(" & ", words);
    }
}
