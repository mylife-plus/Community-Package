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
  /** The notice's [NoticeTarget], as stored; null without one. */
  target_json: string | null;
};

/**
 * What a notice keeps of the deleted feedback or comment besides its text,
 * so the author sees it as it looked. Stored as `notices.target_json`.
 * Times are epoch milliseconds.
 */
export type NoticeTarget = {
  postedAt: number;
  /** A feedback's type; absent for a comment. */
  feedbackType?: string;
  description?: string;
  steps?: string[];
  screenPath?: string;
  osVersion?: string;
  appVersion?: string;
  deviceModel?: string;
};

/**
 * The fields a notice adds to its JSON for [stored] (`notices.target_json`):
 * `postedAt` as ISO 8601 and the rest as kept. Empty for notices from
 * before it was kept, or when it can't be read.
 */
export function noticeTargetJson(stored: string | null): Record<string, unknown> {
  if (stored === null) return {};
  let target: NoticeTarget;
  try {
    target = JSON.parse(stored) as NoticeTarget;
  } catch {
    return {};
  }
  if (typeof target !== 'object' || target === null || typeof target.postedAt !== 'number') return {};
  return { ...target, postedAt: new Date(target.postedAt).toISOString() };
}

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
      `SELECT b.target_type, b.target_text, b.feedback_number, b.reason, b.until_at, b.note, b.notice_id, n.target_json
       FROM blocks b LEFT JOIN notices n ON n.id = b.notice_id
       WHERE b.app_id = ?1 AND b.anon_id = ?2 AND b.until_at > ?3
       ORDER BY b.until_at DESC LIMIT 1`,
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
        ...noticeTargetJson(block.target_json),
      });
    }
  }
  await next();
});
