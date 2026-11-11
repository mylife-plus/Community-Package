import { Hono } from 'hono';
import { type AppEnv } from '../lib/context';
import { ApiError } from '../lib/errors';
import { FEEDBACK_SELECT, type FeedbackRow, feedbackJson } from '../lib/feedback';
import { similarRateLimit } from '../lib/rateLimit';
import { findSimilar } from '../lib/similar';
import { graphemeCount, readJsonBody } from '../lib/text';

/** Shortest text worth searching for; the app waits for this many characters. */
export const MIN_SIMILAR_TEXT_LENGTH = 15;

/** Longest text searched for. A Problem's search text has its steps too, so this stays above the post limit. */
export const MAX_SIMILAR_TEXT_LENGTH = 2000;

export const similar = new Hono<AppEnv>();

// Similar feedback while a new post is typed: `{ text }` → `{ items }`,
// best match first.
//
// The text is a post that is not saved yet, maybe typed before the user
// agreed to the privacy notice. It is never stored or logged, also not in
// error logs: nothing below puts it, or an error message that might quote
// it, into console output.
similar.post('/', similarRateLimit, async (c) => {
  const text = readSearchText(await readJsonBody(c.req.raw));
  const appId = c.get('appId');

  let matches;
  try {
    matches = await findSimilar(c.env, appId, text);
  } catch (err) {
    // Only the error's type: a message could quote the input.
    console.error('similar: search failed', { appId, error: err instanceof Error ? err.name : typeof err });
    throw new ApiError('server_error', 'Similar search failed', 503);
  }
  if (matches.length === 0) return c.json({ items: [] });

  // Rows that are gone (deleted, or a dev database reseeded) drop out here.
  const ids = matches.map((m) => m.id);
  const placeholders = ids.map((_, i) => `?${i + 3}`).join(', ');
  const { results } = await c.env.DB.prepare(
    `SELECT ${FEEDBACK_SELECT} FROM feedback f WHERE f.app_id = ?2 AND f.id IN (${placeholders})`,
  )
    .bind(c.get('anonId'), appId, ...ids)
    .all<FeedbackRow>();

  const byId = new Map(results.map((row) => [row.id, row]));
  const rows = ids.flatMap((id) => {
    const row = byId.get(id);
    return row ? [row] : [];
  });
  return c.json({ items: await feedbackJson(c, rows) });
});

function readSearchText(fields: Record<string, unknown>): string {
  const { text } = fields;
  if (typeof text !== 'string') {
    throw new ApiError('bad_request', 'Invalid text', 400, { field: 'text' });
  }
  const trimmed = text.trim();
  const length = graphemeCount(trimmed);
  if (length < MIN_SIMILAR_TEXT_LENGTH || length > MAX_SIMILAR_TEXT_LENGTH) {
    throw new ApiError('bad_request', `Text must be ${MIN_SIMILAR_TEXT_LENGTH} to ${MAX_SIMILAR_TEXT_LENGTH} characters`, 400, {
      field: 'text',
    });
  }
  return trimmed;
}
