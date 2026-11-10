-- Unlink (POST /v1/me/unlink) finds a user's hearts and comments by their
-- anonymous ID. Reactions are keyed (feedback_id, anon_id), so neither
-- lookup had an index of its own.
CREATE INDEX idx_reactions_anon ON reactions (anon_id);
CREATE INDEX idx_comments_author ON comments (author_id);
