-- The deleted feedback or comment as it looked, so the author's notice can
-- show it as its card: a JSON object with when it was posted and, for a
-- feedback, its type and a Problem's description, screen, steps and device
-- details. NULL on notices from before this migration.
ALTER TABLE notices ADD COLUMN target_json TEXT;
