import { Hono } from 'hono';
import { type AppEnv, requireAnonId } from '../lib/context';
import { decodeCursor, encodeCursor } from '../lib/cursor';
import { noticeTargetJson } from '../lib/blocks';
import { ApiError } from '../lib/errors';
import { FEEDBACK_SELECT, type FeedbackRow, UNREAD_COMMENTS, UNREAD_STATUS, feedbackJson } from '../lib/feedback';
import { readSearchMatch } from '../lib/listQuery';
import { writeRateLimit } from '../lib/rateLimit';
import { readPathId } from '../lib/text';
import { PAGE_SIZE } from './feedback';

const MY_COMMENT_SORTS = ['newest', 'oldest'] as const;
type MyCommentSort = (typeof MY_COMMENT_SORTS)[number];

type MyCommentRow = FeedbackRow & {
  c_id: number;
  c_parent_id: number | null;
  c_text: string;
  c_created_at: number;
  c_updated_at: number;
};

/** The caller's own state in one app: unread marks, notices and unlinking. */
export const me = new Hono<AppEnv>();

// Which of the caller's own feedback has news: comments from someone else
// or a status set since they last opened it. Without an anonymous ID
// nothing is theirs, so nothing is unread.
me.get('/unread', async (c) => {
  const anonId = c.get('anonId');
  if (!anonId) return c.json({ hasUnread: false, count: 0, numbers: [] });
  const { results } = await c.env.DB.prepare(
    `SELECT f.number FROM feedback f
     WHERE f.app_id = ?2 AND f.author_id = ?1 AND (${UNREAD_COMMENTS} OR ${UNREAD_STATUS})
     ORDER BY f.number DESC`,
  )
    .bind(anonId, c.get('appId'))
    .all<{ number: number }>();
  const numbers = results.map((row) => row.number);
  return c.json({ hasUnread: numbers.length > 0, count: numbers.length, numbers });
});

// The caller's own comments and replies in this app, for My History:
// newest or oldest first, searched like the comment lists, in pages of
// PAGE_SIZE. Each comes with its feedback, as the lists show it. Deleted
// comments and anything unlinked are not theirs any more, so not listed.
me.get('/comments', async (c) => {
  const sortParam = c.req.query('sort') || 'newest';
  if (!(MY_COMMENT_SORTS as readonly string[]).includes(sortParam)) {
    throw new ApiError('bad_request', 'Invalid sort', 400);
  }
  const sort = sortParam as MyCommentSort;
  const match = readSearchMatch(c.req.query('q'));
  const cursor = decodeCursor(c.req.query('cursor'), sort, false);
  const anonId = c.get('anonId');
  if (!anonId) return c.json({ items: [], nextCursor: null });

  const params: unknown[] = [anonId, c.get('appId')];
  const param = (value: unknown) => {
    params.push(value);
    return `?${params.length}`;
  };
  const where = ['f.app_id = ?2', 'c.author_id = ?1', 'c.deleted_at IS NULL'];
  if (match !== null) {
    where.push(`c.id IN (SELECT rowid FROM comments_fts WHERE comments_fts MATCH ${param(match)})`);
  }
  if (cursor) {
    where.push(
      `(c.created_at, c.id) ${sort === 'oldest' ? '>' : '<'} (${param(cursor.createdAt)}, ${param(cursor.id)})`,
    );
  }
  const order = sort === 'oldest' ? 'c.created_at ASC, c.id ASC' : 'c.created_at DESC, c.id DESC';
  const { results } = await c.env.DB.prepare(
    `SELECT c.id AS c_id, c.parent_id AS c_parent_id, c.text AS c_text,
       c.created_at AS c_created_at, c.updated_at AS c_updated_at, ${FEEDBACK_SELECT}
     FROM comments c JOIN feedback f ON f.id = c.feedback_id
     WHERE ${where.join(' AND ')}
     ORDER BY ${order} LIMIT ${param(PAGE_SIZE + 1)}`,
  )
    .bind(...params)
    .all<MyCommentRow>();

  const page = results.slice(0, PAGE_SIZE);
  const last = page.at(-1);
  const nextCursor =
    results.length > PAGE_SIZE && last
      ? encodeCursor({ sort, count: null, createdAt: last.c_created_at, id: last.c_id })
      : null;
  const feedback = await feedbackJson(c, page);
  return c.json({
    items: page.map((row, i) => ({
      id: row.c_id,
      parentId: row.c_parent_id,
      text: row.c_text,
      edited: row.c_updated_at > row.c_created_at,
      createdAt: new Date(row.c_created_at).toISOString(),
      feedback: feedback[i],
    })),
    nextCursor,
  });
});

/** Most unseen notices sent at once; the next ones come after these are seen. */
export const MAX_NOTICES = 20;

type NoticeRow = {
  id: number;
  target_type: 'feedback' | 'comment';
  feedback_number: number;
  target_text: string;
  reason: string;
  note: string | null;
  until_at: number | null;
  created_at: number;
  target_json: string | null;
};

// The caller's notices in this app that they haven't seen yet, oldest
// first: what the admin deleted of theirs, the rule, the admin's note and,
// while it lasts, the end of the block (null without one or once it has
// ended). Without an anonymous ID nothing is theirs.
me.get('/notices', async (c) => {
  const anonId = c.get('anonId');
  if (!anonId) return c.json({ items: [] });
  const { results } = await c.env.DB.prepare(
    `SELECT id, target_type, feedback_number, target_text, reason, note, until_at, created_at, target_json FROM notices
     WHERE app_id = ?1 AND anon_id = ?2 AND seen_at IS NULL
     ORDER BY id LIMIT ?3`,
  )
    .bind(c.get('appId'), anonId, MAX_NOTICES)
    .all<NoticeRow>();
  const now = Date.now();
  return c.json({
    items: results.map((row) => ({
      id: row.id,
      targetType: row.target_type,
      feedbackNumber: row.feedback_number,
      targetText: row.target_text,
      reason: row.reason,
      note: row.note,
      until: row.until_at !== null && row.until_at > now ? new Date(row.until_at).toISOString() : null,
      createdAt: new Date(row.created_at).toISOString(),
      ...noticeTargetJson(row.target_json),
    })),
  });
});

// The author tapped OK on notice :id: it isn't sent again. Safe to repeat.
// 404 for a notice that isn't the caller's in this app.
me.post('/notices/:id/seen', requireAnonId, async (c) => {
  const id = readPathId(c.req.param('id'), 'Invalid id');
  const db = c.env.DB;
  const params = [id, c.get('appId'), c.get('anonId')];
  const [, found] = await db.batch([
    db.prepare('UPDATE notices SET seen_at = ?4 WHERE id = ?1 AND app_id = ?2 AND anon_id = ?3 AND seen_at IS NULL')
      .bind(...params, Date.now()),
    db.prepare('SELECT 1 FROM notices WHERE id = ?1 AND app_id = ?2 AND anon_id = ?3').bind(...params),
  ]);
  if (!found?.results.length) throw new ApiError('not_found', 'Notice not found', 404);
  return c.json({ id });
});

// Unlink: removes the caller's anonymous ID from everything they wrote or
// hearted in this app. Feedback and comments stay, without an author.
// Hearts stay too, under a made-up ID that can never match a real one
// (real IDs are UUIDs with dashes), so the counts stay right. Read marks
// go, and so do the admin's notices to them and their ended blocks, which
// keep deleted text. A running block stays until it ends (the cron deletes
// it then), so unlinking can't end a block early. One batch,
// so one transaction (https://developers.cloudflare.com/d1/worker-api/d1-database/#batch).
// The ID itself stays on the phone and links new posts again. The post log
// stays too (lib/dailyLimit.ts), so unlinking doesn't reset the daily limit.
me.post('/unlink', requireAnonId, writeRateLimit, async (c) => {
  const anonId = c.get('anonId');
  const appId = c.get('appId');
  const db = c.env.DB;
  const inApp = 'SELECT id FROM feedback WHERE app_id = ?2';
  const results = await db.batch([
    db
      .prepare(
        `UPDATE reactions SET anon_id = 'unlinked-' || lower(hex(randomblob(16)))
         WHERE anon_id = ?1 AND feedback_id IN (${inApp})`,
      )
      .bind(anonId, appId),
    db.prepare(`DELETE FROM reads WHERE anon_id = ?1 AND feedback_id IN (${inApp})`).bind(anonId, appId),
    db
      .prepare(`UPDATE comments SET author_id = NULL WHERE author_id = ?1 AND feedback_id IN (${inApp})`)
      .bind(anonId, appId),
    db.prepare('UPDATE feedback SET author_id = NULL WHERE author_id = ?1 AND app_id = ?2').bind(anonId, appId),
    db.prepare('DELETE FROM notices WHERE anon_id = ?1 AND app_id = ?2').bind(anonId, appId),
    db.prepare('DELETE FROM blocks WHERE anon_id = ?1 AND app_id = ?2 AND until_at <= ?3').bind(anonId, appId, Date.now()),
  ]);
  const changed = (i: number) => results[i]?.meta.changes ?? 0;
  return c.json({ feedback: changed(3), comments: changed(2), reactions: changed(0) });
});
