package com.qelvori.search.repository;

import java.util.UUID;

/** One search hit as returned by the database: the note id plus a highlighted snippet. */
public interface SearchRow {

    UUID getId();

    String getSnippet();
}
