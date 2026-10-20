package com.qelvori.note.service;

import java.util.UUID;

/** Filters for the active note list; {@code null} values mean "any". */
public record NoteFilter(boolean archived, Boolean favorite, UUID folderId, UUID tagId) {
}
