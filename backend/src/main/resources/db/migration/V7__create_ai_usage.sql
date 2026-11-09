-- One row per successful AI request: used for per-user limits and token tracking.
-- The note text sent to the AI and its answer are deliberately not stored.
CREATE TABLE ai_usage (
    id             UUID PRIMARY KEY,
    user_id        UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    scope          VARCHAR(30) NOT NULL,
    operation      VARCHAR(30) NOT NULL,
    provider       VARCHAR(50) NOT NULL,
    model          VARCHAR(100) NOT NULL,
    input_tokens   INTEGER,
    output_tokens  INTEGER,
    created_at     TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE INDEX idx_ai_usage_user_id_created_at ON ai_usage (user_id, created_at DESC);
