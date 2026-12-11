import { Hono } from 'hono';
import type { AppEnv } from '../lib/context';
import { currencyOf } from '../lib/currency';
import { type ManualTipRow, toManualTipJson } from '../lib/manual';
import { syncTips, TIPS_MIN_REFRESH_MS, TIPS_STALE_MS } from '../lib/stripe';

/**
 * The Tips tab: the app's tips from the cache, newest first. The phone
 * groups them by year and month in its own time zone.
 */
export const tips = new Hono<AppEnv>();

tips.get('/', async (c) => {
  const db = c.env.DB;
  const appId = c.get('appId');

  // Stale or never read, or a pull-to-refresh (`refresh=1`) at least a
  // minute after the last read: read Stripe first. If Stripe fails, the
  // cache is still served; the cron trigger tries again.
  const app = await db
    .prepare(
      `SELECT a.payment_link_id, s.synced_at FROM apps a
       LEFT JOIN tip_sync s ON s.app_id = a.id WHERE a.id = ?`,
    )
    .bind(appId)
    .first<{ payment_link_id: string | null; synced_at: number | null }>();
  let checkedAt = app?.synced_at ?? null;
  const age = checkedAt === null ? Infinity : Date.now() - checkedAt;
  const refresh = c.req.query('refresh') === '1';
  // What a pull-to-refresh did, so the app can say so: read Stripe
  // ('done'), skipped because the last read is under a minute old
  // ('too_soon'), or Stripe failed ('failed').
  let outcome: 'done' | 'too_soon' | 'failed' | undefined;
  if (app?.payment_link_id && (age > TIPS_STALE_MS || (refresh && age >= TIPS_MIN_REFRESH_MS))) {
    try {
      const now = Date.now();
      await syncTips(c.env, appId, app.payment_link_id, now);
      checkedAt = now;
      outcome = 'done';
    } catch (err) {
      console.error('tips: sync on read failed', { appId, err: String(err) });
      outcome = 'failed';
    }
  } else if (app?.payment_link_id) {
    outcome = 'too_soon';
  }

  const { results } = await db
    .prepare('SELECT name, amount_cents, created_at FROM tips WHERE app_id = ? ORDER BY created_at DESC, session_id')
    .bind(appId)
    .all<{ name: string; amount_cents: number; created_at: number }>();
  const { results: manualRows } = await db
    .prepare('SELECT id, date, emoji, title, amount_cents FROM manual_tips WHERE app_id = ?')
    .bind(appId)
    .all<ManualTipRow>();
  const stripeItems = results.map((t) => ({
    name: t.name,
    amountCents: t.amount_cents,
    createdAt: new Date(t.created_at).toISOString(),
  }));
  // Tips the admin added are mixed in by their day (noon UTC).
  const items = [...stripeItems, ...manualRows.map(toManualTipJson)].sort((a, b) =>
    b.createdAt.localeCompare(a.createdAt),
  );
  const totalCents = items.reduce((sum, t) => sum + t.amountCents, 0);
  return c.json({
    // When Stripe was last read for this app; null before the first read.
    checkedAt: checkedAt === null ? null : new Date(checkedAt).toISOString(),
    ...(refresh && outcome ? { refresh: outcome } : {}),
    currency: currencyOf(c.env),
    totalCents,
    items,
  });
});
