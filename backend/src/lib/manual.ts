import { ApiError } from './errors';
import { graphemeCount } from './text';

/**
 * Costs that belong to no feedback and tips given outside Stripe, both
 * added by the admin (migration 0008).
 */

/** Longest cost description (Johannes's Figma comment: max 100). */
export const MAX_COST_DESCRIPTION = 100;

/** Longest manual tip title (Johannes's Figma comment: max 25). */
export const MAX_TIP_TITLE = 25;

/** Longest category name. Not in Figma; as long as a tip title. */
export const MAX_CATEGORY_NAME = 25;

/** The category every app starts with. */
export const DEFAULT_CATEGORY = { emoji: '🔄', name: 'Maintenance' };

const DATE_PATTERN = /^(\d{4})-(\d{2})-(\d{2})$/;

/** A calendar day `YYYY-MM-DD` that exists, from 2000 to tomorrow (time zones). */
export function readDate(value: unknown): string {
  const match = typeof value === 'string' ? DATE_PATTERN.exec(value) : null;
  if (match) {
    const [, y, m, d] = match.map(Number) as [number, number, number, number];
    const day = new Date(Date.UTC(y, m - 1, d));
    const tomorrow = Date.now() + 24 * 60 * 60_000;
    if (day.getUTCMonth() === m - 1 && day.getUTCDate() === d && y >= 2000 && day.getTime() <= tomorrow) {
      return value as string;
    }
  }
  throw new ApiError('bad_request', 'Invalid date', 400, { field: 'date' });
}

/** A trimmed, required text of 1 to [max] characters, for [field]. */
export function readShortText(value: unknown, field: string, max: number): string {
  const trimmed = typeof value === 'string' ? value.trim() : '';
  const length = graphemeCount(trimmed);
  if (length === 0 || length > max) {
    throw new ApiError(
      'bad_request',
      `${field} must be 1 to ${max} characters`,
      400,
      length === 0 ? { field } : { field, maxLength: max },
    );
  }
  return trimmed;
}

/**
 * One emoji (one user-perceived character), or none: null, missing or
 * blank. None is stored as '' (the columns are NOT NULL) and sent as null.
 */
export function readEmoji(value: unknown): string {
  if (value === undefined || value === null || value === '') return '';
  if (typeof value === 'string' && value.length <= 16 && graphemeCount(value) === 1 && value.trim() === value) {
    return value;
  }
  throw new ApiError('bad_request', 'Invalid emoji', 400, { field: 'emoji' });
}

/** A category in the API's shape: no emoji is null. */
export function toCategoryJson(row: CategoryRow) {
  return { id: row.id, emoji: row.emoji || null, name: row.name };
}

/** An amount of 1 cent to [max] cents. */
export function readAmount(value: unknown, max: number): number {
  if (typeof value === 'number' && Number.isSafeInteger(value) && value >= 1 && value <= max) return value;
  throw new ApiError('bad_request', 'Invalid amountCents', 400, { field: 'amountCents' });
}

/** Adds the default category to an app that has none (apps added after migration 0008). */
export async function ensureDefaultCategory(db: D1Database, appId: string): Promise<void> {
  await db
    .prepare(
      `INSERT INTO cost_categories (app_id, emoji, name, created_at)
       SELECT ?1, ?2, ?3, ?4 WHERE NOT EXISTS (SELECT 1 FROM cost_categories WHERE app_id = ?1)`,
    )
    .bind(appId, DEFAULT_CATEGORY.emoji, DEFAULT_CATEGORY.name, Date.now())
    .run();
}

export type CategoryRow = { id: number; emoji: string; name: string };

export type ManualCostRow = {
  id: number;
  date: string;
  description: string;
  amount_cents: number;
  category_id: number;
  category_emoji: string;
  category_name: string;
};

export const MANUAL_COST_SELECT = `
  c.id, c.date, c.description, c.amount_cents,
  k.id AS category_id, k.emoji AS category_emoji, k.name AS category_name
  FROM costs c JOIN cost_categories k ON k.id = c.category_id`;

export function toManualCostJson(row: ManualCostRow) {
  return {
    id: row.id,
    date: row.date,
    description: row.description,
    amountCents: row.amount_cents,
    category: toCategoryJson({ id: row.category_id, emoji: row.category_emoji, name: row.category_name }),
  };
}

export type ManualTipRow = { id: number; date: string; emoji: string; title: string; amount_cents: number };

/**
 * A manual tip in the Tips list's shape. `createdAt` is noon UTC of its
 * day, for ordering next to Stripe tips; the app shows it by `date`.
 */
export function toManualTipJson(row: ManualTipRow) {
  return {
    id: row.id,
    manual: true,
    name: row.emoji ? `${row.emoji} ${row.title}` : row.title,
    emoji: row.emoji || null,
    title: row.title,
    date: row.date,
    amountCents: row.amount_cents,
    createdAt: `${row.date}T12:00:00.000Z`,
  };
}
