package com.qelvori.search.repository;

import com.qelvori.note.entity.Note;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;

public interface SearchRepository extends Repository<Note, UUID> {

    /**
     * Searches the user's notes that are not in the trash, best matches first.
     * {@code tsQuery} must already be a valid tsquery string (see {@code SearchService}).
     */
    @Query(value = """
            SELECT n.id AS id,
                   ts_headline('qelvori', coalesce(nullif(n.content, ''), n.title), q.query,
                       'StartSel=<mark>, StopSel=</mark>, MaxWords=35, MinWords=15, MaxFragments=2,
                        FragmentDelimiter=" … "') AS snippet
            FROM notes n, to_tsquery('qelvori', :tsQuery) AS q(query)
            WHERE n.user_id = :userId
              AND n.deleted_at IS NULL
              AND n.search_vector @@ q.query
              AND (CAST(:folderId AS uuid) IS NULL OR n.folder_id = CAST(:folderId AS uuid))
              AND (CAST(:tagId AS uuid) IS NULL OR EXISTS (
                    SELECT 1 FROM note_tags nt WHERE nt.note_id = n.id AND nt.tag_id = CAST(:tagId AS uuid)))
            ORDER BY ts_rank(n.search_vector, q.query) DESC, n.updated_at DESC
            """,
            countQuery = """
            SELECT count(*)
            FROM notes n, to_tsquery('qelvori', :tsQuery) AS q(query)
            WHERE n.user_id = :userId
              AND n.deleted_at IS NULL
              AND n.search_vector @@ q.query
              AND (CAST(:folderId AS uuid) IS NULL OR n.folder_id = CAST(:folderId AS uuid))
              AND (CAST(:tagId AS uuid) IS NULL OR EXISTS (
                    SELECT 1 FROM note_tags nt WHERE nt.note_id = n.id AND nt.tag_id = CAST(:tagId AS uuid)))
            """,
            nativeQuery = true)
    Page<SearchRow> search(UUID userId, String tsQuery, UUID folderId, UUID tagId, Pageable pageable);

    /**
     * The ids of the user's notes (not in the trash, archived included) that best match {@code tsQuery},
     * best first. Used to find the notes the assistant answers from.
     */
    @Query(value = """
            SELECT n.id
            FROM notes n, to_tsquery('qelvori', :tsQuery) AS q(query)
            WHERE n.user_id = :userId
              AND n.deleted_at IS NULL
              AND n.search_vector @@ q.query
            ORDER BY ts_rank(n.search_vector, q.query) DESC, n.updated_at DESC
            LIMIT :limit
            """, nativeQuery = true)
    List<UUID> findRelevant(UUID userId, String tsQuery, int limit);
}
