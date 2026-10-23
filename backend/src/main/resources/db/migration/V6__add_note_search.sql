-- Full-text search over note titles and content.
-- The "qelvori" configuration ignores case and accents, so "sifre" finds "Şifre" and "IŞIK" finds "ışık".
CREATE EXTENSION IF NOT EXISTS unaccent;

CREATE TEXT SEARCH CONFIGURATION qelvori (COPY = simple);
ALTER TEXT SEARCH CONFIGURATION qelvori
    ALTER MAPPING FOR hword, hword_part, word WITH unaccent, simple;

-- title matches rank higher than content matches
ALTER TABLE notes ADD COLUMN search_vector TSVECTOR GENERATED ALWAYS AS (
    setweight(to_tsvector('qelvori', coalesce(title, '')), 'A') ||
    setweight(to_tsvector('qelvori', coalesce(content, '')), 'B')
) STORED;

CREATE INDEX idx_notes_search_vector ON notes USING GIN (search_vector);
