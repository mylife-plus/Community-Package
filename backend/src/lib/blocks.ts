import { createMiddleware } from 'hono/factory';
import type { AppEnv } from './context';
import { ApiError } from './errors';

/** The community rules a block can name, as shown in the Rules sheet. */
export const BLOCK_REASONS = ['private_info', 'unrelated', 'hate'] as const;
export type BlockReason = (typeof BLOCK_REASONS)[number];

/** Longest block, in whole days. There is no permanent block. */
export const MAX_BLOCK_DAYS = 365;

/** Longest note the admin can add to a deletion, in characters. */
export const MAX_NOTE_LENGTH = 200;

const DAY_MS = 24 * 60 * 60 * 1000;

type BlockRow = {
  target_type: 'feedback' | 'comment';
  target_text: string;
  feedback_number: number | null;
  reason: string;
  until_at: number;
  note: string | null;
  notice_id: number | null;
};

/**
 * Deletes the notices that have done their job: seen, and with no block or
 * one that has ended. Notices keep deleted text, and the privacy notice
 * promises nothing is kept longer than needed. Run by the cron trigger.
 * Returns how many went.
 */
export async function pruneNotices(db: D1Database, now = Date.now()): Promise<number> {
  const result = await db
    .prepare('DELETE FROM notices WHERE seen_at IS NOT NULL AND (until_at IS NULL OR until_at <= ?1)')
    .bind(now)
    .run();
  return result.meta.changes;
}

/**
 * Deletes the blocks that have ended. A block keeps the deleted text and
 * the admin's note, and an ended one refuses nothing any more. Run by the
 * cron trigger. Returns how many went.
 */
export async function pruneBlocks(db: D1Database, now = Date.now()): Promise<number> {
  const result = await db.prepare('DELETE FROM blocks WHERE until_at <= ?1').bind(now).run();
  return result.meta.changes;
}

/** When a block of [days] days that starts at [now] ends. */
export function blockUntil(now: number, days: number): number {
  return now + days * DAY_MS;
}

/**
 * The caller's block in this app that ends last, or null. Blocks only apply
 * in the app where they were set.
 */
export async function activeBlock(db: D1Database, appId: string, anonId: string, now = Date.now()): Promise<BlockRow | null> {
  return db
    .prepare(
      `SELECT target_type, target_text, feedback_number, reason, until_at, note, notice_id FROM blocks
       WHERE app_id = ?1 AND anon_id = ?2 AND until_at > ?3
       ORDER BY until_at DESC LIMIT 1`,
    )
    .bind(appId, anonId, now)
    .first<BlockRow>();
}

/**
 * For writes and hearts: a blocked user gets `blocked` (403) with what the
 * popup needs: the rule, the admin's note, until when and the deleted text.
 * The app shows every such error as the notice popup, so the block's notice
 * counts as seen from then on. The anonymous ID is never part of it. The
 * admin is never blocked.
 */
export const refuseBlocked = createMiddleware<AppEnv>(async (c, next) => {
  const anonId = c.get('anonId');
  if (anonId && !c.get('isAdmin')) {
    const block = await activeBlock(c.env.DB, c.get('appId'), anonId);
    if (block) {
      if (block.notice_id !== null) {
        await c.env.DB.prepare('UPDATE notices SET seen_at = ?2 WHERE id = ?1 AND seen_at IS NULL')
          .bind(block.notice_id, Date.now())
          .run();
      }
      throw new ApiError('blocked', 'You are blocked from posting', 403, {
        reason: block.reason,
        until: new Date(block.until_at).toISOString(),
        targetType: block.target_type,
        targetText: block.target_text,
        feedbackNumber: block.feedback_number,
        note: block.note,
      });
    }
  }
  await next();
});
