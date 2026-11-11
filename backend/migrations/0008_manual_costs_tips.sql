-- Costs that belong to no feedback (maintenance, servers, ...) and tips
-- given outside Stripe, both added by the admin. Each app has its own.
-- Dates are the calendar day the admin picked, as 'YYYY-MM-DD'.

CREATE TABLE cost_categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  app_id TEXT NOT NULL REFERENCES apps(id),
  emoji TEXT NOT NULL,
  name TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  UNIQUE (app_id, name)
);

-- Every app starts with "Maintenance"; apps added later get it on first use.
INSERT INTO cost_categories (app_id, emoji, name, created_at)
SELECT id, '🔄', 'Maintenance', 0 FROM apps;

CREATE TABLE costs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  app_id TEXT NOT NULL REFERENCES apps(id),
  category_id INTEGER NOT NULL REFERENCES cost_categories(id),
  date TEXT NOT NULL,
  description TEXT NOT NULL,
  amount_cents INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE INDEX idx_costs_app_date ON costs (app_id, date);

CREATE TABLE manual_tips (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  app_id TEXT NOT NULL REFERENCES apps(id),
  date TEXT NOT NULL,
  emoji TEXT NOT NULL,
  title TEXT NOT NULL,
  amount_cents INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE INDEX idx_manual_tips_app_date ON manual_tips (app_id, date);
