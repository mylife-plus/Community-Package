-- Feedback posted while signed in as the admin, like comments.is_admin.
-- The admin's own feedback can't be blocked. Older rows stay 0.
ALTER TABLE feedback ADD COLUMN is_admin INTEGER NOT NULL DEFAULT 0;
