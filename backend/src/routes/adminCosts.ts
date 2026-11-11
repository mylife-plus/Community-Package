import { Hono } from 'hono';
import { type AppEnv, appContext, requireAdmin } from '../lib/context';
import { ApiError } from '../lib/errors';
import {
  type CategoryRow,
  MANUAL_COST_SELECT,
  MAX_CATEGORY_NAME,
  MAX_COST_DESCRIPTION,
  MAX_TIP_TITLE,
  type ManualCostRow,
  type ManualTipRow,
  ensureDefaultCategory,
  readAmount,
  readDate,
  readEmoji,
  readShortText,
  toManualCostJson,
  toManualTipJson,
} from '../lib/manual';
import { readJsonBody, readPathId } from '../lib/text';
import { MAX_COST_CENTS } from './admin';

/**
 * `/admin`: costs that belong to no feedback, their categories, and tips
 * given outside Stripe. Admin only, per app (X-App-Id).
 */
export const adminCosts = new Hono<AppEnv>();

adminCosts.use('/cost-categories', appContext, requireAdmin);
adminCosts.use('/costs', appContext, requireAdmin);
adminCosts.use('/costs/*', appContext, requireAdmin);
adminCosts.use('/tips', appContext, requireAdmin);
adminCosts.use('/tips/*', appContext, requireAdmin);

// The app's categories, oldest first, so "Maintenance" leads.
adminCosts.get('/cost-categories', async (c) => {
  const db = c.env.DB;
  const appId = c.get('appId');
  await ensureDefaultCategory(db, appId);
  const { results } = await db
    .prepare('SELECT id, emoji, name FROM cost_categories WHERE app_id = ? ORDER BY created_at, id')
    .bind(appId)
    .all<CategoryRow>();
  return c.json({ items: results });
});

// A new category. A name the app already has returns that category.
adminCosts.post('/cost-categories', async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const emoji = readEmoji(fields.emoji);
  const name = readShortText(fields.name, 'name', MAX_CATEGORY_NAME);
  const appId = c.get('appId');
  const row = await c.env.DB.prepare(
    `INSERT INTO cost_categories (app_id, emoji, name, created_at) VALUES (?1, ?2, ?3, ?4)
     ON CONFLICT (app_id, name) DO UPDATE SET name = name
     RETURNING id, emoji, name`,
  )
    .bind(appId, emoji, name, Date.now())
    .first<CategoryRow>();
  return c.json(row, 201);
});

adminCosts.post('/costs', async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const date = readDate(fields.date);
  const description = readShortText(fields.description, 'description', MAX_COST_DESCRIPTION);
  const amount = readAmount(fields.amountCents, MAX_COST_CENTS);
  const categoryId = typeof fields.categoryId === 'number' ? fields.categoryId : NaN;
  const db = c.env.DB;
  const appId = c.get('appId');
  const category = await db
    .prepare('SELECT id FROM cost_categories WHERE id = ? AND app_id = ?')
    .bind(categoryId, appId)
    .first();
  if (!category) throw new ApiError('bad_request', 'Unknown category', 400, { field: 'categoryId' });

  const inserted = await db
    .prepare(
      `INSERT INTO costs (app_id, category_id, date, description, amount_cents, created_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6) RETURNING id`,
    )
    .bind(appId, categoryId, date, description, amount, Date.now())
    .first<{ id: number }>();
  const row = await db
    .prepare(`SELECT ${MANUAL_COST_SELECT} WHERE c.id = ?`)
    .bind(inserted!.id)
    .first<ManualCostRow>();
  return c.json(toManualCostJson(row!), 201);
});

adminCosts.delete('/costs/:id', async (c) => {
  const id = readPathId(c.req.param('id'), 'Invalid id');
  const result = await c.env.DB.prepare('DELETE FROM costs WHERE id = ? AND app_id = ?').bind(id, c.get('appId')).run();
  if (!result.meta.changes) throw new ApiError('not_found', 'Cost not found', 404);
  return c.json({ id });
});

adminCosts.post('/tips', async (c) => {
  const fields = await readJsonBody(c.req.raw);
  const date = readDate(fields.date);
  const emoji = readEmoji(fields.emoji);
  const title = readShortText(fields.title, 'title', MAX_TIP_TITLE);
  const amount = readAmount(fields.amountCents, MAX_COST_CENTS);
  const row = await c.env.DB.prepare(
    `INSERT INTO manual_tips (app_id, date, emoji, title, amount_cents, created_at)
     VALUES (?1, ?2, ?3, ?4, ?5, ?6) RETURNING id, date, emoji, title, amount_cents`,
  )
    .bind(c.get('appId'), date, emoji, title, amount, Date.now())
    .first<ManualTipRow>();
  return c.json(toManualTipJson(row!), 201);
});

adminCosts.delete('/tips/:id', async (c) => {
  const id = readPathId(c.req.param('id'), 'Invalid id');
  const result = await c.env.DB.prepare('DELETE FROM manual_tips WHERE id = ? AND app_id = ?')
    .bind(id, c.get('appId'))
    .run();
  if (!result.meta.changes) throw new ApiError('not_found', 'Tip not found', 404);
  return c.json({ id });
});
