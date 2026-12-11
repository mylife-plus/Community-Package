import { Hono } from 'hono';
import type { AppEnv } from '../lib/context';
import { currencyOf } from '../lib/currency';
import { FEEDBACK_SELECT, type FeedbackRow, feedbackJson } from '../lib/feedback';
import { MANUAL_COST_SELECT, type ManualCostRow, toManualCostJson } from '../lib/manual';

/**
 * The Costs tab: the total, the feedback the admin set a cost on, and the
 * costs the admin added on their own (`manual`, newest day first).
 */
export const costs = new Hono<AppEnv>();

// Newest first. Few items carry a cost, so the list is not paged.
costs.get('/', async (c) => {
  const db = c.env.DB;
  const appId = c.get('appId');
  const [list, total, manual] = await db.batch([
    db
      .prepare(
        `SELECT ${FEEDBACK_SELECT} FROM feedback f
         WHERE f.app_id = ?2 AND f.cost_cents IS NOT NULL AND f.cost_cents > 0
         ORDER BY f.created_at DESC, f.id DESC`,
      )
      .bind(c.get('anonId'), appId),
    db
      .prepare(
        `SELECT (SELECT COALESCE(SUM(cost_cents), 0) FROM feedback WHERE app_id = ?1 AND cost_cents > 0)
              + (SELECT COALESCE(SUM(amount_cents), 0) FROM costs WHERE app_id = ?1) AS total`,
      )
      .bind(appId),
    db.prepare(`SELECT ${MANUAL_COST_SELECT} WHERE c.app_id = ? ORDER BY c.date DESC, c.id DESC`).bind(appId),
  ]);
  const rows = (list?.results ?? []) as FeedbackRow[];
  const totalCents = (total?.results[0] as { total: number } | undefined)?.total ?? 0;
  const manualRows = (manual?.results ?? []) as ManualCostRow[];
  return c.json({
    currency: currencyOf(c.env),
    totalCents,
    items: await feedbackJson(c, rows),
    manual: manualRows.map(toManualCostJson),
  });
});
