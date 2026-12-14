import type { Context } from 'hono';
import type { AppEnv } from './context';
import { ApiError } from './errors';

/** The rolling window the daily post limit counts in: the last 24 hours. */
export const DAILY_WINDOW_MS = 24 * 60 * 60 * 1000;

/** New posts per user and app in any 24 hours when `DAILY_POST_LIMIT` isn't set. */
export const DEFAULT_DAILY_POST_LIMIT = 5;

/**
 * The Worker var `DAILY_POST_LIMIT` as a whole number of at least 1, set
 * as text ("5") or as a number. Missing or anything else is the default.
 */
export function dailyPostLimit(env: Env): number {
  const raw: unknown = env.DAILY_POST_LIMIT;
  const value = typeof raw === 'string' && /^\s*\d+\s*$/.test(raw) ? Number(raw) : raw;
  if (typeof value === 'number' && Number.isSafeInteger(value) && value >= 1) return value;
  if (raw !== undefined) console.error('daily limit: DAILY_POST_LIMIT is not a whole number of at least 1');
  return DEFAULT_DAILY_POST_LIMIT;
}

/**
 * Counts a new feedback, comment or reply against the daily limit: at most
 * `DAILY_POST_LIMIT` in any 24 hours per user and app. Logs the post's time
 * and returns the entry's ID, so a post that then fails can give it back
 * ([returnPostSlot]). Over the limit: `daily_limit` (429) with the limit and
 * `nextAt`, when the next post fits. The admin is never limited and nothing
 * is logged for them (null). The count and the insert are one statement,
 * so two posts at the same moment can't both take the last slot.
 */
export async function takePostSlot(c: Context<AppEnv>, now = Date.now()): Promise<number | null> {
  const anonId = c.get('anonId');
  if (c.get('isAdmin') || anonId === null) return null;
  const db = c.env.DB;
  const appId = c.get('appId');
  const limit = dailyPostLimit(c.env);
  const since = now - DAILY_WINDOW_MS;

  const taken = await db
    .prepare(
      `INSERT INTO post_log (app_id, anon_id, posted_at)
       SELECT ?1, ?2, ?3
       WHERE (SELECT COUNT(*) FROM post_log WHERE app_id = ?1 AND anon_id = ?2 AND posted_at > ?4) < ?5
       RETURNING id`,
    )
    .bind(appId, anonId, now, since, limit)
    .first<{ id: number }>();
  if (taken) return taken.id;

  // The next post fits once the limit-th newest entry is 24 hours old: the
  // oldest one, unless the limit was lowered since.
  const due = await db
    .prepare(
      `SELECT posted_at FROM post_log WHERE app_id = ?1 AND anon_id = ?2 AND posted_at > ?3
       ORDER BY posted_at DESC LIMIT 1 OFFSET ?4`,
    )
    .bind(appId, anonId, since, limit - 1)
    .first<{ posted_at: number }>();
  const nextAt = due ? due.posted_at + DAILY_WINDOW_MS : now;
  throw new ApiError('daily_limit', `You can post ${limit} times in 24 hours`, 429, {
    limit,
    nextAt: new Date(nextAt).toISOString(),
  });
}

/** Gives back the slot [takePostSlot] took for a post that wasn't saved. */
export async function returnPostSlot(db: D1Database, id: number | null): Promise<void> {
  if (id === null) return;
  await db.prepare('DELETE FROM post_log WHERE id = ?1').bind(id).run();
}

/**
 * Runs [post], which saves a new feedback, comment or reply, in a slot of
 * the daily limit. When [post] fails, the slot goes back and the error is
 * passed on.
 */
export async function withPostSlot<T>(c: Context<AppEnv>, post: () => Promise<T>): Promise<T> {
  const slot = await takePostSlot(c);
  try {
    return await post();
  } catch (err) {
    await returnPostSlot(c.env.DB, slot).catch((returnErr) =>
      console.error('daily limit: returning a slot failed', { err: String(returnErr) }),
    );
    throw err;
  }
}

/**
 * Deletes the log entries that are 24 hours old: they no longer count, and
 * the log keeps anonymous IDs. Run by the cron trigger. Returns how many
 * went.
 */
export async function prunePostLog(db: D1Database, now = Date.now()): Promise<number> {
  const result = await db
    .prepare('DELETE FROM post_log WHERE posted_at <= ?1')
    .bind(now - DAILY_WINDOW_MS)
    .run();
  return result.meta.changes;
}
