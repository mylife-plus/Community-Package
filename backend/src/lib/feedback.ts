import type { Context } from 'hono';
import type { AppEnv } from './context';
import { currencyOf } from './currency';
import { Translator } from './translate';

/**
 * When the caller last opened their own feedback `f`: the read mark, or the
 * time they posted it. `?1` is the caller's anonymous ID.
 */
const SEEN_AT = `COALESCE(
  (SELECT rd.last_seen_at FROM reads rd WHERE rd.anon_id = ?1 AND rd.feedback_id = f.id),
  f.created_at)`;

/**
 * The caller's own feedback `f` has comments from someone else that came in
 * after they last opened it. Comments deleted since don't count. A comment
 * without an author (the admin, or an unlinked user) is someone else's.
 */
export const UNREAD_COMMENTS = `(?1 IS NOT NULL AND f.author_id = ?1 AND EXISTS (
  SELECT 1 FROM comments uc
  WHERE uc.feedback_id = f.id AND uc.deleted_at IS NULL AND uc.created_at > ${SEEN_AT}
    AND (uc.author_id IS NULL OR uc.author_id != ?1)))`;

/**
 * The admin set a status on the caller's own feedback `f` after they last
 * opened it. Only while it still has one: a cleared status shows nothing.
 */
export const UNREAD_STATUS = `(?1 IS NOT NULL AND f.author_id = ?1 AND f.status IS NOT NULL AND EXISTS (
  SELECT 1 FROM feedback_events ue
  WHERE ue.feedback_id = f.id AND ue.kind IN ('planned', 'in_progress', 'done') AND ue.at > ${SEEN_AT}))`;

/**
 * Columns read for a feedback item, as seen by the caller.
 * `?1` must be bound to the caller's anonymous ID, or null.
 * `author_id` is never selected, so it can never leak into a response.
 */
export const FEEDBACK_SELECT = `
  f.id, f.number, f.type, f.text, f.lang, f.status, f.cost_cents, f.github_url,
  f.screen_path, f.steps_json, f.description, f.os_version, f.app_version, f.device_model,
  f.reaction_count, f.comment_count, f.created_at, f.updated_at, f.is_admin,
  CASE WHEN ?1 IS NOT NULL AND f.author_id = ?1 THEN 1 ELSE 0 END AS is_mine,
  EXISTS (SELECT 1 FROM reactions r WHERE r.feedback_id = f.id AND r.anon_id = ?1) AS reacted,
  ${UNREAD_COMMENTS} AS unread_comments,
  ${UNREAD_STATUS} AS unread_status`;

export type FeedbackRow = {
  id: number;
  number: number;
  type: 'improvement' | 'problem' | 'idea';
  text: string;
  lang: string;
  status: 'planned' | 'in_progress' | 'done' | null;
  cost_cents: number | null;
  github_url: string | null;
  screen_path: string | null;
  steps_json: string | null;
  description: string | null;
  os_version: string | null;
  app_version: string | null;
  device_model: string | null;
  reaction_count: number;
  comment_count: number;
  created_at: number;
  updated_at: number;
  is_admin: number;
  is_mine: number;
  reacted: number;
  unread_comments: number;
  unread_status: number;
};

/** The JSON shape of a feedback item in API responses. */
export function toFeedbackJson(row: FeedbackRow, currency: string) {
  return {
    number: row.number,
    type: row.type,
    text: row.text,
    lang: row.lang,
    status: row.status,
    costCents: row.cost_cents,
    currency,
    githubUrl: row.github_url,
    screenPath: row.screen_path,
    steps: parseSteps(row),
    description: row.description,
    osVersion: row.os_version,
    appVersion: row.app_version,
    deviceModel: row.device_model,
    reactionCount: row.reaction_count,
    commentCount: row.comment_count,
    reacted: row.reacted === 1,
    isMine: row.is_mine === 1,
    isAdmin: row.is_admin === 1,
    // Only ever true on the caller's own feedback.
    unread: row.unread_comments === 1 || row.unread_status === 1,
    unreadComments: row.unread_comments === 1,
    unreadStatus: row.unread_status === 1,
    createdAt: new Date(row.created_at).toISOString(),
    updatedAt: new Date(row.updated_at).toISOString(),
  };
}

/**
 * [rows] as JSON, each with `translation` (the reader's language, or null
 * to show the original) and `translationPending`. See lib/translate.ts.
 */
export async function feedbackJson(c: Context<AppEnv>, rows: FeedbackRow[], translator = new Translator(c)) {
  for (const row of rows) wantFeedback(translator, row);
  await translator.run();
  const currency = currencyOf(c.env);
  return rows.map((row) => translatedFeedbackJson(translator, row, currency));
}

/** Asks [translator] for the texts of [row] that a reader sees. */
export function wantFeedback(translator: Translator, row: FeedbackRow): void {
  const steps = parseSteps(row);
  if (row.type === 'problem' && steps !== null) {
    translator.wantGroup(row.lang, problemParts(row.description, steps));
  } else {
    translator.want(row.lang, row.text);
  }
}

/**
 * [row] as JSON with its translation, once [translator] has run.
 *
 * A Problem's description and steps are translated together, so the
 * steps have the description as context; any part not translated keeps
 * its original, and its `text` is rebuilt from the parts. `translation`
 * is null when no part is translated.
 */
export function translatedFeedbackJson(translator: Translator, row: FeedbackRow, currency: string) {
  const json = toFeedbackJson(row, currency);
  const steps = json.steps;
  if (row.type === 'problem' && steps !== null) {
    const translated = translator.getGroup(row.lang, problemParts(row.description, steps));
    const texts = translated.texts;
    if (texts === null) return { ...json, translation: null, translationPending: translated.pending };
    const offset = row.description === null ? 0 : 1;
    const newDescription = row.description === null ? null : (texts[0] ?? row.description);
    const newSteps = steps.map((step, i) => texts[i + offset] ?? step);
    return {
      ...json,
      translation: { text: problemText(newDescription, newSteps), description: newDescription, steps: newSteps },
      translationPending: false,
    };
  }
  const text = translator.get(row.lang, row.text);
  return {
    ...json,
    translation: text.text === null ? null : { text: text.text, description: null, steps: null },
    translationPending: text.pending,
  };
}

/** A Problem's description (if any) and steps, the parts translated together. */
function problemParts(description: string | null, steps: string[]): string[] {
  return description === null ? steps : [description, ...steps];
}

/**
 * The text of a Problem, kept for search, similar search and translation:
 * the description (if any), a blank line, then the numbered steps.
 */
export function problemText(description: string | null, steps: string[]): string {
  const numbered = steps.map((step, i) => `${i + 1}. ${step}`).join('\n');
  return description === null ? numbered : `${description}\n\n${numbered}`;
}

function parseSteps(row: FeedbackRow): string[] | null {
  if (row.steps_json === null) return null;
  try {
    const steps: unknown = JSON.parse(row.steps_json);
    if (Array.isArray(steps) && steps.every((s) => typeof s === 'string')) return steps;
  } catch {
    // Logged below.
  }
  console.error('feedback: bad steps_json', { id: row.id });
  return null;
}
