CREATE TABLE notes (
    id          UUID PRIMARY KEY,
    title       VARCHAR(200) NOT NULL,
    content     TEXT,
    created_at  TIMESTAMP WITH TIME ZONE NOT NULL,
    updated_at  TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE INDEX idx_notes_updated_at ON notes (updated_at DESC);
