import { type Context, Hono } from 'hono';
import { login } from '../lib/admin';
import { BLOCK_REASONS, type BlockReason, MAX_BLOCK_DAYS, MAX_NOTE_LENGTH, type NoticeTarget, blockUntil } from '../lib/blocks';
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

/** `/admin`: login, the admin's own settings on a feedback, and removals for breaking a rule. */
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

type RuleTarget = { type: 'feedback'; number: number } | { type: 'comment'; id: number };

/** A deletion for breaking a rule. */
type Removal = {
  target: RuleTarget;
  reason: BlockReason;
  /** The admin's note to the author, or null. */
  note: string | null;
  /** How long the author is blocked for, or null for no block. */
  days: number | null;
};

type Removed = {
  /** False when the content had no author to tell (unlinked, or the admin's). */
  notice: boolean;
  /** When the block ends, or null without one. */
  until: number | null;
  /** The commented feedback with its new count; null when the feedback itself went. */
  feedback: Awaited<ReturnType<typeof feedbackJson>>[number] | null;
};

/**
 * `POST /admin/removals` with `{ feedbackNumber }` or `{ commentId }`, plus
 * `{ reason, note?, days? }`. Deletes that feedback or comment for breaking
 * [reason] (a comment with replies stays as a "Comment deleted"
 * placeholder). Its author gets a notice with the deleted text, the rule
 * and the note, shown the next time they open the community screens; with
 * `days` (1 to 365) they are also blocked from posting, commenting and
 * hearting in this app until then. Content without an author (unlinked, or
 * written by the admin) is deleted with no notice and no block.
 *
 * The author's anonymous ID is read and stored on the server only; the
 * response never carries it. Returns `{ notice, block, feedback }`: whether
 * a notice was left, `{ reason, until }` or null, and the commented feedback
 * with its new count, or null when the feedback itself was deleted.
 */
admin.post('/removals', appContext, requireAdmin, async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const removal: Removal = {
    target: readRuleTarget(fields),
    reason: readReason(fields.reason),
    note: readNote(fields.note),
    days: fields.days === undefined || fields.days === null ? null : readDays(fields.days),
  };
  const removed = await removeForRule(c, removal, false);
  return c.json({
    notice: removed.notice,
    block: removed.until === null ? null : { reason: removal.reason, until: new Date(removed.until).toISOString() },
    feedback: removed.feedback,
  });
});

/**
 * `POST /admin/blocks` with `{ feedbackNumber }` or `{ commentId }`, plus
 * `{ reason, days }`: the removal above with a block and no note, for app
 * versions from before removals. Content without an author is refused.
 * Returns `{ block: { reason, until }, feedback }`.
 */
admin.post('/blocks', appContext, requireAdmin, async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const target = readRuleTarget(fields);
  const reason = readReason(fields.reason);
  const days = readDays(fields.days);
  const removed = await removeForRule(c, { target, reason, note: null, days }, true);
  const until = new Date(removed.until ?? 0).toISOString();
  return c.json({ block: { reason, until }, feedback: removed.feedback }, 201);
});

/**
 * Deletes [removal]'s target, leaves its author a notice and, with days, a
 * block, in one batch, so one transaction
 * (https://developers.cloudflare.com/d1/worker-api/d1-database/#batch).
 * With [requireAuthor], content without an author is refused (400) instead.
 */
async function removeForRule(c: Context<AppEnv>, removal: Removal, requireAuthor: boolean): Promise<Removed> {
  const db = c.env.DB;
  const appId = c.get('appId');
  const now = Date.now();
  const { target } = removal;

  const content = await findContent(db, appId, target);
  const author = content.author_id !== null && content.is_admin === 0 ? content.author_id : null;
  if (author === null && requireAuthor) throw noAuthor();
  const until = author !== null && removal.days !== null ? blockUntil(now, removal.days) : null;

  const statements: D1PreparedStatement[] = [];
  if (author !== null) {
    statements.push(
      db
        .prepare(
          `INSERT INTO notices (app_id, anon_id, target_type, feedback_number, target_text, reason, note, until_at, created_at,
             target_json)
           VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)`,
        )
        .bind(
          appId,
          author,
          target.type,
          content.number,
          content.text,
          removal.reason,
          removal.note,
          until,
          now,
          JSON.stringify(content.original),
        ),
    );
  }
  if (author !== null && until !== null) {
    // The notice just added is this author's newest in the app: the batch
    // is one transaction.
    statements.push(
      db
        .prepare(
          `INSERT INTO blocks (app_id, anon_id, target_type, target_id, reason, until_at, created_at, target_text,
             feedback_number, note, notice_id)
           VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, (SELECT MAX(id) FROM notices WHERE app_id = ?1 AND anon_id = ?2))`,
        )
        .bind(appId, author, target.type, content.id, removal.reason, until, now, content.text, content.number, removal.note),
    );
  }

  if (content.comment === null) {
    await db.batch([...statements, db.prepare('DELETE FROM feedback WHERE id = ?1').bind(content.id)]);
    c.executionCtx.waitUntil(
      removeFeedback(c.env, [content.id]).catch((err) =>
        console.error('similar: removing failed', {
          id: content.id,
          error: err instanceof Error ? err.message : String(err),
        }),
      ),
    );
    return { notice: author !== null, until, feedback: null };
  }
  const results = await db.batch([
    ...statements,
    ...deleteCommentStatements(db, content.comment, null, true),
    db.prepare(`SELECT ${FEEDBACK_SELECT} FROM feedback f WHERE f.id = ?2`).bind(c.get('anonId'), content.comment.feedback_id),
  ]);
  const item = results.at(-1)?.results[0] as FeedbackRow | undefined;
  const feedback = item ? ((await feedbackJson(c, [item]))[0] ?? null) : null;
  return { notice: author !== null, until, feedback };
}

type Content = {
  id: number;
  /** The feedback's number, or the number of the commented feedback. */
  number: number;
  text: string;
  author_id: string | null;
  is_admin: number;
  /** The comment, or null for a feedback. */
  comment: OwnComment | null;
  /** What its author's notice keeps of it besides the text. */
  original: NoticeTarget;
};

type FeedbackContentRow = Omit<Content, 'comment' | 'original'> & {
  type: string;
  created_at: number;
  description: string | null;
  steps_json: string | null;
  screen_path: string | null;
  os_version: string | null;
  app_version: string | null;
  device_model: string | null;
};

/** The steps kept as `steps_json`, or null when there are none or they can't be read. */
function readSteps(stored: string | null): string[] | null {
  if (stored === null) return null;
  try {
    const steps: unknown = JSON.parse(stored);
    return Array.isArray(steps) ? steps.filter((step): step is string => typeof step === 'string') : null;
  } catch {
    return null;
  }
}

/** [row]'s type, posting time and, when set, a Problem's fields. */
function feedbackOriginal(row: FeedbackContentRow): NoticeTarget {
  const original: NoticeTarget = { postedAt: row.created_at, feedbackType: row.type };
  if (row.description !== null) original.description = row.description;
  const steps = readSteps(row.steps_json);
  if (steps !== null) original.steps = steps;
  if (row.screen_path !== null) original.screenPath = row.screen_path;
  if (row.os_version !== null) original.osVersion = row.os_version;
  if (row.app_version !== null) original.appVersion = row.app_version;
  if (row.device_model !== null) original.deviceModel = row.device_model;
  return original;
}

/** [target] in this app; 404 when missing (or, for a comment, already deleted). */
async function findContent(db: D1Database, appId: string, target: RuleTarget): Promise<Content> {
  if (target.type === 'feedback') {
    const row = await db
      .prepare(
        `SELECT id, number, text, author_id, is_admin, type, created_at, description, steps_json, screen_path,
           os_version, app_version, device_model
         FROM feedback WHERE app_id = ?1 AND number = ?2`,
      )
      .bind(appId, target.number)
      .first<FeedbackContentRow>();
    if (!row) throw new ApiError('not_found', 'Feedback not found', 404);
    const { id, number, text, author_id, is_admin } = row;
    return { id, number, text, author_id, is_admin, comment: null, original: feedbackOriginal(row) };
  }
  const row = await db
    .prepare(
      `SELECT c.id, c.feedback_id, c.parent_id, c.text, c.author_id, c.is_admin, c.created_at, f.number FROM comments c
       JOIN feedback f ON f.id = c.feedback_id
       WHERE c.id = ?1 AND f.app_id = ?2 AND c.deleted_at IS NULL`,
    )
    .bind(target.id, appId)
    .first<OwnComment & Omit<Content, 'comment' | 'original'> & { created_at: number }>();
  if (!row) throw new ApiError('not_found', 'Comment not found', 404);
  return { ...row, comment: row, original: { postedAt: row.created_at } };
}

/** Content without an author (unlinked) and the admin's own content can't be blocked. */
function noAuthor(): ApiError {
  return new ApiError('bad_request', 'This content has no author to block', 400, { field: 'author' });
}

function readRuleTarget(fields: Record<string, unknown>): RuleTarget {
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

/** The admin's note: trimmed, null when left out or blank. */
function readNote(value: unknown): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'string') throw new ApiError('bad_request', 'Invalid note', 400, { field: 'note' });
  const note = value.trim();
  if (note === '') return null;
  if (graphemeCount(note) > MAX_NOTE_LENGTH) {
    throw new ApiError('bad_request', `note must be at most ${MAX_NOTE_LENGTH} characters`, 400, {
      field: 'note',
      maxLength: MAX_NOTE_LENGTH,
    });
  }
  return note;
}

function readDays(value: unknown): number {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 1 || value > MAX_BLOCK_DAYS) {
    throw new ApiError('bad_request', `Block for 1 to ${MAX_BLOCK_DAYS} days`, 400, { field: 'days' });
  }
  return value;
}
