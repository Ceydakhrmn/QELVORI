-- The idea incubator: a note can get a new AI layer a day, three in all.
-- incubation_stage is NULL when the note is not incubating, 0..3 otherwise (3 = done).
ALTER TABLE notes
    ADD COLUMN incubation_stage   INTEGER CHECK (incubation_stage BETWEEN 0 AND 3),
    ADD COLUMN last_incubated_at  TIMESTAMP WITH TIME ZONE,
    -- when the next layer is due; NULL when nothing is due (not incubating, or done)
    ADD COLUMN next_incubation_at TIMESTAMP WITH TIME ZONE;

-- the hourly job looks for notes whose next layer is due
CREATE INDEX idx_notes_next_incubation ON notes (next_incubation_at)
    WHERE next_incubation_at IS NOT NULL AND deleted_at IS NULL;
