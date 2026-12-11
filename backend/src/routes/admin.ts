import { Hono } from 'hono';
import { login } from '../lib/admin';
import { BLOCK_REASONS, type BlockReason, MAX_BLOCK_DAYS, blockUntil } from '../lib/blocks';
import { type AppEnv, appContext, requireAdmin } from '../lib/context';
import { ApiError } from '../lib/errors';
import { FEEDBACK_SELECT, type FeedbackRow, feedbackJson } from '../lib/feedback';
import { adminLoginRateLimit } from '../lib/rateLimit';
import { removeFeedback } from '../lib/similar';
import { graphemeCount, readJsonBody, readPathId } from '../lib/text';
import { type OwnComment, deleteCommentStatements } from './comments';

/** Highest cost the admin can set: 1,000,000 in the backend's currency. */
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
  return c.json((await feedbackJson(c, [row]))[0]);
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

type BlockTarget = { type: 'feedback'; number: number } | { type: 'comment'; id: number };

/**
 * `POST /admin/blocks` with `{ feedbackNumber }` or `{ commentId }`, plus
 * `{ reason, days }`. Blocks the author of that feedback or comment from
 * posting in this app for 1 to 365 days, and deletes the content (a comment
 * with replies stays as a "Comment deleted" placeholder). The block keeps the
 * text, so the author's popup can show what was blocked.
 *
 * The author's anonymous ID is read and stored on the server only; the
 * response never carries it. Returns `{ block: { reason, until }, feedback }`,
 * where `feedback` is the commented feedback with its new count, or null when
 * the feedback itself was deleted.
 */
admin.post('/blocks', appContext, requireAdmin, async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const target = readBlockTarget(fields);
  const reason = readReason(fields.reason);
  const days = readDays(fields.days);
  const db = c.env.DB;
  const appId = c.get('appId');
  const now = Date.now();
  const until = blockUntil(now, days);

  const insertBlock = (author: string, targetType: string, targetId: number, text: string, feedbackNumber: number) =>
    db
      .prepare(
        `INSERT INTO blocks (app_id, anon_id, target_type, target_id, reason, until_at, created_at, target_text, feedback_number)
         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)`,
      )
      .bind(appId, author, targetType, targetId, reason, until, now, text, feedbackNumber);

  let feedback: Awaited<ReturnType<typeof feedbackJson>>[number] | null = null;
  if (target.type === 'feedback') {
    const row = await db
      .prepare('SELECT id, number, text, author_id, is_admin FROM feedback WHERE app_id = ?1 AND number = ?2')
      .bind(appId, target.number)
      .first<{ id: number; number: number; text: string; author_id: string | null; is_admin: number }>();
    if (!row) throw new ApiError('not_found', 'Feedback not found', 404);
    if (row.author_id === null || row.is_admin === 1) throw noAuthor();
    // One batch, so one transaction
    // (https://developers.cloudflare.com/d1/worker-api/d1-database/#batch).
    await db.batch([
      insertBlock(row.author_id, 'feedback', row.id, row.text, row.number),
      db.prepare('DELETE FROM feedback WHERE id = ?1').bind(row.id),
    ]);
    c.executionCtx.waitUntil(
      removeFeedback(c.env, [row.id]).catch((err) =>
        console.error('similar: removing failed', { id: row.id, error: err instanceof Error ? err.message : String(err) }),
      ),
    );
  } else {
    const row = await db
      .prepare(
        `SELECT c.id, c.feedback_id, c.parent_id, c.text, c.author_id, c.is_admin, f.number FROM comments c
         JOIN feedback f ON f.id = c.feedback_id
         WHERE c.id = ?1 AND f.app_id = ?2 AND c.deleted_at IS NULL`,
      )
      .bind(target.id, appId)
      .first<OwnComment & { author_id: string | null; is_admin: number; number: number }>();
    if (!row) throw new ApiError('not_found', 'Comment not found', 404);
    if (row.author_id === null || row.is_admin === 1) throw noAuthor();
    const results = await db.batch([
      insertBlock(row.author_id, 'comment', row.id, row.text, row.number),
      ...deleteCommentStatements(db, row, null, true),
      db.prepare(`SELECT ${FEEDBACK_SELECT} FROM feedback f WHERE f.id = ?2`).bind(c.get('anonId'), row.feedback_id),
    ]);
    const item = results.at(-1)?.results[0] as FeedbackRow | undefined;
    feedback = item ? ((await feedbackJson(c, [item]))[0] ?? null) : null;
  }

  return c.json({ block: { reason, until: new Date(until).toISOString() }, feedback }, 201);
});

/** Content without an author (unlinked) and the admin's own content can't be blocked. */
function noAuthor(): ApiError {
  return new ApiError('bad_request', 'This content has no author to block', 400, { field: 'author' });
}

function readBlockTarget(fields: Record<string, unknown>): BlockTarget {
  const { feedbackNumber, commentId } = fields;
  const valid = (value: unknown): value is number =>
    typeof value === 'number' && Number.isSafeInteger(value) && value >= 1;
  if (feedbackNumber !== undefined && commentId === undefined && valid(feedbackNumber)) {
    return { type: 'feedback', number: feedbackNumber };
  }
  if (commentId !== undefined && feedbackNumber === undefined && valid(commentId)) {
    return { type: 'comment', id: commentId };
  }
  throw new ApiError('bad_request', 'Give either feedbackNumber or commentId', 400, { field: 'target' });
}

function readReason(value: unknown): BlockReason {
  if (typeof value !== 'string' || !(BLOCK_REASONS as readonly string[]).includes(value)) {
    throw new ApiError('bad_request', 'Invalid reason', 400, { field: 'reason' });
  }
  return value as BlockReason;
}

function readDays(value: unknown): number {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 1 || value > MAX_BLOCK_DAYS) {
    throw new ApiError('bad_request', `Block for 1 to ${MAX_BLOCK_DAYS} days`, 400, { field: 'days' });
  }
  return value;
}
