import { Hono } from 'hono';
import { login } from '../lib/admin';
import { type AppEnv, appContext, requireAdmin } from '../lib/context';
import { ApiError } from '../lib/errors';
import { FEEDBACK_SELECT, type FeedbackRow, toFeedbackJson } from '../lib/feedback';
import { adminLoginRateLimit } from '../lib/rateLimit';
import { graphemeCount, readJsonBody, readPathId } from '../lib/text';

/** Highest cost the admin can set: USD 1,000,000. */
export const MAX_COST_CENTS = 100_000_000;

/** Longest GitHub issue link. */
export const MAX_GITHUB_URL_LENGTH = 300;

const STATUSES = new Set(['planned', 'in_progress', 'done']);

/** `/admin`: login, and the admin's own settings on a feedback. */
export const admin = new Hono<AppEnv>();

// The login is the same for every app, so it needs no X-App-Id.
admin.post('/login', adminLoginRateLimit, async (c) => {
  const fields = await readJsonBody(c.req.raw);
  if (typeof fields.email !== 'string' || typeof fields.password !== 'string') {
    throw new ApiError('bad_request', 'Email and password are required', 400);
  }
  return c.json({ token: await login(c.env, fields.email, fields.password) });
});

type AdminChanges = {
  status?: string | null;
  costCents?: number | null;
  githubUrl?: string | null;
};

/**
 * `PATCH /admin/feedback/:number` with any of `{ status, costCents,
 * githubUrl }`. Fields left out stay as they are; `null` clears one.
 *
 * A new status is added to the timeline and counts as news for the author
 * (unread dots). Clearing the status adds nothing to the timeline, and the
 * author can then delete the feedback again.
 */
admin.patch('/feedback/:number', appContext, requireAdmin, async (c) => {
  const number = readPathId(c.req.param('number'), 'Invalid number');
  const changes = readChanges(await readJsonBody(c.req.raw));
  const db = c.env.DB;
  const appId = c.get('appId');
  const now = Date.now();

  const sets: string[] = [];
  const params: unknown[] = [appId, number, now];
  const param = (value: unknown) => {
    params.push(value);
    return `?${params.length}`;
  };

  const statements: D1PreparedStatement[] = [];
  if (changes.status !== undefined) {
    const status = param(changes.status);
    // Before the UPDATE, while the old status can still be compared.
    statements.push(
      db
        .prepare(
          `INSERT INTO feedback_events (feedback_id, kind, at)
           SELECT id, ?3, ?4 FROM feedback
           WHERE app_id = ?1 AND number = ?2 AND ?3 IS NOT NULL AND status IS NOT ?3`,
        )
        .bind(appId, number, changes.status, now),
    );
    sets.push(
      `last_activity_at = CASE WHEN ${status} IS NOT NULL AND status IS NOT ${status} THEN ?3 ELSE last_activity_at END`,
      `status = ${status}`,
    );
  }
  if (changes.costCents !== undefined) sets.push(`cost_cents = ${param(changes.costCents)}`);
  if (changes.githubUrl !== undefined) sets.push(`github_url = ${param(changes.githubUrl)}`);

  if (sets.length > 0) {
    statements.push(
      db.prepare(`UPDATE feedback SET ${sets.join(', ')} WHERE app_id = ?1 AND number = ?2`).bind(...params),
    );
  }
  statements.push(
    db.prepare(`SELECT ${FEEDBACK_SELECT} FROM feedback f WHERE f.app_id = ?2 AND f.number = ?3`).bind(c.get('anonId'), appId, number),
  );

  // One batch, so one transaction
  // (https://developers.cloudflare.com/d1/worker-api/d1-database/#batch).
  const results = await db.batch(statements);
  const row = results.at(-1)?.results[0] as FeedbackRow | undefined;
  if (!row) throw new ApiError('not_found', 'Feedback not found', 404);
  return c.json(toFeedbackJson(row));
});

function readChanges(fields: Record<string, unknown>): AdminChanges {
  const changes: AdminChanges = {};
  if ('status' in fields) {
    const { status } = fields;
    if (status !== null && (typeof status !== 'string' || !STATUSES.has(status))) {
      throw new ApiError('bad_request', 'Invalid status', 400, { field: 'status' });
    }
    changes.status = status;
  }
  if ('costCents' in fields) {
    const cost = fields.costCents;
    if (cost !== null && (typeof cost !== 'number' || !Number.isSafeInteger(cost) || cost < 0 || cost > MAX_COST_CENTS)) {
      throw new ApiError('bad_request', 'Invalid costCents', 400, { field: 'costCents' });
    }
    changes.costCents = cost;
  }
  if ('githubUrl' in fields) changes.githubUrl = readGithubUrl(fields.githubUrl);
  return changes;
}

/** A link to github.com, trimmed. Null or blank clears it. */
function readGithubUrl(value: unknown): string | null {
  if (value === null) return null;
  if (typeof value !== 'string') {
    throw new ApiError('bad_request', 'Invalid githubUrl', 400, { field: 'githubUrl' });
  }
  const trimmed = value.trim();
  if (trimmed === '') return null;
  if (graphemeCount(trimmed) > MAX_GITHUB_URL_LENGTH) {
    throw new ApiError('bad_request', `githubUrl must be at most ${MAX_GITHUB_URL_LENGTH} characters`, 400, {
      field: 'githubUrl',
      maxLength: MAX_GITHUB_URL_LENGTH,
    });
  }
  let url: URL;
  try {
    url = new URL(trimmed);
  } catch {
    throw new ApiError('bad_request', 'Invalid githubUrl', 400, { field: 'githubUrl' });
  }
  if (url.protocol !== 'https:' || url.hostname !== 'github.com' || url.pathname.length <= 1 || /\s/.test(trimmed)) {
    throw new ApiError('bad_request', 'githubUrl must be a https://github.com/ link', 400, { field: 'githubUrl' });
  }
  return trimmed;
}
