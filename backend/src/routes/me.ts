import { Hono } from 'hono';
import { type AppEnv, requireAnonId } from '../lib/context';
import { UNREAD_COMMENTS, UNREAD_STATUS } from '../lib/feedback';
import { writeRateLimit } from '../lib/rateLimit';

/** The caller's own state in one app: unread marks and unlinking. */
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

// Unlink: removes the caller's anonymous ID from everything they wrote or
// hearted in this app. Feedback and comments stay, without an author.
// Hearts stay too, under a made-up ID that can never match a real one
// (real IDs are UUIDs with dashes), so the counts stay right. Read marks
// go. Block rows are kept: a block holds the ID until it ends. One batch,
// so one transaction (https://developers.cloudflare.com/d1/worker-api/d1-database/#batch).
// The ID itself stays on the phone and links new posts again.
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
  ]);
  const changed = (i: number) => results[i]?.meta.changes ?? 0;
  return c.json({ feedback: changed(3), comments: changed(2), reactions: changed(0) });
});
