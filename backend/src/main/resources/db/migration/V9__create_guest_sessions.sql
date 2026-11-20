-- Anonymous guests: a 7-day trial without an account. Their notes stay on the device; the server only
-- keeps what it needs to limit the free AI quota. The IP address is stored as a salted hash, never as is.
CREATE TABLE guest_sessions (
    id              UUID PRIMARY KEY,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL,
    expires_at      TIMESTAMP WITH TIME ZONE NOT NULL,
    ip_hash         VARCHAR(64) NOT NULL,
    daily_ai_count  INTEGER NOT NULL DEFAULT 0,
    ai_count_date   DATE
);

CREATE INDEX idx_guest_sessions_ip_hash_created_at ON guest_sessions (ip_hash, created_at DESC);
