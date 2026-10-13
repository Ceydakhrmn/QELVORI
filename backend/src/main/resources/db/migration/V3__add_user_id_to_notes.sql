-- Notes now belong to a user. Notes created before authentication existed have no owner
-- and cannot be assigned to anyone, so they are removed (development data only).
DELETE FROM notes;

ALTER TABLE notes
    ADD COLUMN user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE;

DROP INDEX idx_notes_updated_at;
CREATE INDEX idx_notes_user_id_updated_at ON notes (user_id, updated_at DESC);
