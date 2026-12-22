-- Ghost notes: topics a folder's notes never cover, found by Vori. Each one comes with three starting
-- questions and the notes it was inferred from. A dismissed ghost is kept, so its topic is not
-- suggested for the folder again; a filled one points at the draft note written for it.
CREATE TABLE ghost_notes (
    id             UUID PRIMARY KEY,
    user_id        UUID         NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    folder_id      UUID         NOT NULL REFERENCES folders (id) ON DELETE CASCADE,
    topic          VARCHAR(100) NOT NULL,
    -- the topic in a comparable form (lower case, no accents or punctuation), for the overlap checks
    topic_key      VARCHAR(200) NOT NULL,
    reason         VARCHAR(500) NOT NULL,
    -- the three starting questions, one per line
    questions      TEXT         NOT NULL,
    -- ids of the folder's notes the gap was inferred from, comma separated
    based_on       TEXT         NOT NULL,
    status         VARCHAR(20)  NOT NULL,
    filled_note_id UUID REFERENCES notes (id) ON DELETE SET NULL,
    created_at     TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE INDEX idx_ghost_notes_folder_status ON ghost_notes (folder_id, status);

-- The last gap scan of a folder: when it ran and what the folder's notes looked like, so the app can
-- say the folder changed since then.
CREATE TABLE ghost_scans (
    folder_id   UUID PRIMARY KEY REFERENCES folders (id) ON DELETE CASCADE,
    user_id     UUID        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    fingerprint VARCHAR(64) NOT NULL,
    scanned_at  TIMESTAMP WITH TIME ZONE NOT NULL
);
