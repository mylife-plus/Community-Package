import { Hono } from 'hono';
import { type AppEnv } from '../lib/context';
import { ApiError } from '../lib/errors';
import { FEEDBACK_SELECT, type FeedbackRow, feedbackJson } from '../lib/feedback';
import { similarRateLimit } from '../lib/rateLimit';
import { SIMILAR_TOP_K, findSimilar } from '../lib/similar';
import { graphemeCount, readJsonBody } from '../lib/text';

/** Shortest text worth searching for; the app waits for this many characters. */
export const MIN_SIMILAR_TEXT_LENGTH = 15;

/** Longest text searched for. A Problem's search text has its steps too, so this stays above the post limit. */
export const MAX_SIMILAR_TEXT_LENGTH = 2000;

/** The types a search can be limited to. */
const TYPES = new Set(['improvement', 'problem', 'idea']);

export const similar = new Hono<AppEnv>();

// Similar feedback while a new post is typed: `{ text, type? }` →
// `{ items }`, best match first. With a type, only feedback of that type
// (the type the user is writing); without one, any type (apps before
// round 3).
//
// The text is a post that is not saved yet, maybe typed before the user
// agreed to the privacy notice. It is never stored or logged, also not in
// error logs: nothing below puts it, or an error message that might quote
// it, into console output.
similar.post('/', similarRateLimit, async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const text = readSearchText(fields);
  const type = readType(fields);
  const appId = c.get('appId');

  let matches;
  try {
    // The other types drop out below, so a type reads wider.
    matches = await findSimilar(c.env, appId, text, { wide: type !== null });
  } catch (err) {
    // Only the error's type: a message could quote the input.
    console.error('similar: search failed', { appId, error: err instanceof Error ? err.name : typeof err });
    throw new ApiError('server_error', 'Similar search failed', 503);
  }
  if (matches.length === 0) return c.json({ items: [] });

  // Rows that are gone (deleted, or a dev database reseeded) drop out here.
  const ids = matches.map((m) => m.id);
  const placeholders = ids.map((_, i) => `?${i + 4}`).join(', ');
  const { results } = await c.env.DB.prepare(
    `SELECT ${FEEDBACK_SELECT} FROM feedback f
     WHERE f.app_id = ?2 AND (?3 IS NULL OR f.type = ?3) AND f.id IN (${placeholders})`,
  )
    .bind(c.get('anonId'), appId, type, ...ids)
    .all<FeedbackRow>();

  const byId = new Map(results.map((row) => [row.id, row]));
  const rows = ids
    .flatMap((id) => {
      const row = byId.get(id);
      return row ? [row] : [];
    })
    .slice(0, SIMILAR_TOP_K);
  return c.json({ items: await feedbackJson(c, rows) });
});

/** The optional `type`; null for any type. */
function readType(fields: Record<string, unknown>): string | null {
  const { type } = fields;
  if (type === undefined || type === null) return null;
  if (typeof type !== 'string' || !TYPES.has(type)) {
    throw new ApiError('bad_request', 'Invalid type', 400, { field: 'type' });
  }
  return type;
}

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
