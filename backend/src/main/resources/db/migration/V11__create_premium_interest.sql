-- Premium is not for sale yet: who asked to be told when it launches, and from where.
-- One row per user; the row goes when the user leaves the list or deletes the account.
CREATE TABLE premium_interest (
    user_id    UUID PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    -- the screen the user came from: 'profile' or 'daily_limit'; NULL when not sent
    source     VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);
