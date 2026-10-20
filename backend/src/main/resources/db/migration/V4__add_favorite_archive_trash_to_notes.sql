ALTER TABLE notes
    ADD COLUMN is_favorite BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN is_archived BOOLEAN NOT NULL DEFAULT FALSE,
    -- set while the note is in the trash; NULL for active notes
    ADD COLUMN deleted_at  TIMESTAMP WITH TIME ZONE;

-- active (non-trashed) notes are what almost every query reads
CREATE INDEX idx_notes_user_id_active ON notes (user_id, is_archived, updated_at DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_notes_deleted_at ON notes (deleted_at) WHERE deleted_at IS NOT NULL;
