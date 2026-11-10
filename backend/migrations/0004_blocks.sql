-- Blocks: the admin blocks the author of a feedback or comment from posting
-- in one app for a number of days. Blocking also deletes the content, so the
-- block keeps its text for the "you are blocked" popup.

-- The blocked feedback or comment as it read when it was blocked.
ALTER TABLE blocks ADD COLUMN target_text TEXT NOT NULL DEFAULT '';

-- The feedback's number in its app: the blocked feedback, or the feedback
-- the blocked comment was on.
ALTER TABLE blocks ADD COLUMN feedback_number INTEGER;

-- Every write looks up the caller's active block in its app.
CREATE INDEX idx_blocks_active ON blocks (app_id, anon_id, until_at);
