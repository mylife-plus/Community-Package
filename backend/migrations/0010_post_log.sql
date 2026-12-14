-- Daily post limit: when each user posted new feedback or a new comment,
-- per app. Deleted posts leave the feedback and comments tables, so they
-- can't be counted there; this log keeps only the time and still counts
-- them. The cron trigger deletes entries once they are 24 hours old.

CREATE TABLE post_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  app_id TEXT NOT NULL,
  anon_id TEXT NOT NULL,               -- the author; never sent to any app
  posted_at INTEGER NOT NULL
);

-- Each new post counts the author's entries of the last 24 hours.
CREATE INDEX idx_post_log_author ON post_log (app_id, anon_id, posted_at);
