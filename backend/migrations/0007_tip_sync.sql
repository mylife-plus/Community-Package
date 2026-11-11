-- Tips (GET /v1/tips) are a cache of completed Stripe Checkout Sessions,
-- refreshed by the cron trigger and when a read finds them stale.
-- tip_sync holds when each app's tips were last read from Stripe.
CREATE TABLE tip_sync (
  app_id TEXT PRIMARY KEY REFERENCES apps(id),
  synced_at INTEGER NOT NULL           -- Unix epoch milliseconds
);

CREATE INDEX idx_tips_app_created ON tips (app_id, created_at);
