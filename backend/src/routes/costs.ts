import { Hono } from 'hono';
import type { AppEnv } from '../lib/context';
import { FEEDBACK_SELECT, type FeedbackRow, toFeedbackJson } from '../lib/feedback';

/** The Costs tab: the total and the feedback the admin set a cost on. */
export const costs = new Hono<AppEnv>();

// Newest first. Few items carry a cost, so the list is not paged.
costs.get('/', async (c) => {
  const db = c.env.DB;
  const appId = c.get('appId');
  const [list, total] = await db.batch([
    db
      .prepare(
        `SELECT ${FEEDBACK_SELECT} FROM feedback f
         WHERE f.app_id = ?2 AND f.cost_cents IS NOT NULL AND f.cost_cents > 0
         ORDER BY f.created_at DESC, f.id DESC`,
      )
      .bind(c.get('anonId'), appId),
    db
      .prepare('SELECT COALESCE(SUM(cost_cents), 0) AS total FROM feedback WHERE app_id = ? AND cost_cents > 0')
      .bind(appId),
  ]);
  const rows = (list?.results ?? []) as FeedbackRow[];
  const totalCents = (total?.results[0] as { total: number } | undefined)?.total ?? 0;
  return c.json({ totalCents, items: rows.map(toFeedbackJson) });
});
