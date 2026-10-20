CREATE TABLE folders (
    id          UUID PRIMARY KEY,
    user_id     UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    name        VARCHAR(100) NOT NULL,
    color       VARCHAR(7),
    created_at  TIMESTAMP WITH TIME ZONE NOT NULL,
    updated_at  TIMESTAMP WITH TIME ZONE NOT NULL
);

-- folder and tag names are unique per user, ignoring case
CREATE UNIQUE INDEX uk_folders_user_id_name ON folders (user_id, lower(name));

CREATE TABLE tags (
    id          UUID PRIMARY KEY,
    user_id     UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    name        VARCHAR(50) NOT NULL,
    created_at  TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE UNIQUE INDEX uk_tags_user_id_name ON tags (user_id, lower(name));

-- deleting a folder keeps its notes, they just end up without a folder
ALTER TABLE notes ADD COLUMN folder_id UUID REFERENCES folders (id) ON DELETE SET NULL;
CREATE INDEX idx_notes_folder_id ON notes (folder_id);

CREATE TABLE note_tags (
    note_id  UUID NOT NULL REFERENCES notes (id) ON DELETE CASCADE,
    tag_id   UUID NOT NULL REFERENCES tags (id) ON DELETE CASCADE,
    PRIMARY KEY (note_id, tag_id)
);

CREATE INDEX idx_note_tags_tag_id ON note_tags (tag_id);
