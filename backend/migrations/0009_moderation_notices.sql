-- Moderation notices: when the admin deletes someone's feedback or comment
-- for breaking a rule, its author is told why the next time they open the
-- community screens: the deleted text, the rule, the admin's note and the
-- end of the block that came with it, if any.

CREATE TABLE notices (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  app_id TEXT NOT NULL,
  anon_id TEXT NOT NULL,               -- the author; never sent to any app
  target_type TEXT NOT NULL CHECK (target_type IN ('feedback','comment')),
  -- The deleted feedback's number, or the number of the feedback the
  -- deleted comment was on.
  feedback_number INTEGER NOT NULL,
  target_text TEXT NOT NULL,           -- the deleted text as it read
  reason TEXT NOT NULL,                -- the broken rule
  note TEXT,                           -- the admin's note, up to 200 characters
  until_at INTEGER,                    -- the end of the block, when there is one
  created_at INTEGER NOT NULL,
  seen_at INTEGER                      -- when the author was shown it
);

-- Each opening of the community screens asks for the caller's unseen notices.
CREATE INDEX idx_notices_unseen ON notices (app_id, anon_id, seen_at);

-- A block made with a notice keeps its note, for the popup a blocked user
-- sees when trying to post, and its notice, which that popup shows too.
ALTER TABLE blocks ADD COLUMN note TEXT;
ALTER TABLE blocks ADD COLUMN notice_id INTEGER;
