import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it } from 'vitest';

// The admin secrets are test values from vitest.config.ts.
const BASE = 'https://example.com/v1';
let token = '';

type Category = { id: number; emoji: string | null; name: string };
type Cost = { id: number; date: string; description: string; amountCents: number; category: Category };
type TipItem = { id?: number; manual?: boolean; name: string; emoji?: string | null; title?: string; date?: string; amountCents: number; createdAt: string };

function call(method: string, path: string, { app = 'inventory', admin = true, body }: { app?: string; admin?: boolean; body?: unknown } = {}) {
  const headers: Record<string, string> = { 'X-App-Id': app };
  if (admin) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  return exports.default.fetch(`${BASE}${path}?lang=en`, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
}

async function json<T>(res: Response, status = 200): Promise<T> {
  expect(res.status).toBe(status);
  return (await res.json()) as T;
}

const categories = async (app = 'inventory') => (await json<{ items: Category[] }>(await call('GET', '/admin/cost-categories', { app }))).items;

beforeAll(async () => {
  await env.DB.batch([
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('inventory', 'Inventory')"),
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('money', 'money')"),
  ]);
  const res = await exports.default.fetch(`${BASE}/admin/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: 'admin@example.com', password: 'test-password' }),
  });
  token = (await json<{ token: string }>(res)).token;
});

describe('admin only', () => {
  it('refuses every route without the admin token', async () => {
    for (const [method, path] of [
      ['GET', '/admin/cost-categories'],
      ['POST', '/admin/cost-categories'],
      ['POST', '/admin/costs'],
      ['DELETE', '/admin/costs/1'],
      ['PUT', '/admin/costs/1'],
      ['POST', '/admin/tips'],
      ['DELETE', '/admin/tips/1'],
      ['PUT', '/admin/tips/1'],
    ] as const) {
      const res = await call(method, path, { admin: false, body: method === 'POST' || method === 'PUT' ? {} : undefined });
      expect(res.status, `${method} ${path}`).toBe(401);
    }
  });
});

describe('cost categories', () => {
  it('every app starts with 🔄 Maintenance, and the admin adds more per app', async () => {
    const [first] = await categories();
    expect(first).toMatchObject({ emoji: '🔄', name: 'Maintenance' });

    const added = await json<Category>(await call('POST', '/admin/cost-categories', { body: { emoji: '🖥️', name: ' Servers ' } }), 201);
    expect(added).toMatchObject({ emoji: '🖥️', name: 'Servers' });
    expect((await categories()).map((k) => k.name)).toEqual(['Maintenance', 'Servers']);
    expect((await categories('money')).map((k) => k.name)).toEqual(['Maintenance']);

    // The same name again gives the same category.
    const again = await json<Category>(await call('POST', '/admin/cost-categories', { body: { emoji: '💾', name: 'Servers' } }), 201);
    expect(again.id).toBe(added.id);
  });

  it('checks the emoji and the name', async () => {
    for (const body of [{ emoji: 'ab', name: 'X' }, { emoji: ' 🔧', name: 'X' }, { emoji: '🔧', name: '' }, { emoji: '🔧', name: 'x'.repeat(26) }]) {
      expect((await call('POST', '/admin/cost-categories', { body })).status).toBe(400);
    }
  });
});

describe('manual costs', () => {
  it('adds a cost that shows on the Costs tab and in the total; delete takes it out', async () => {
    const [maintenance] = await categories();
    await env.DB.prepare(
      `INSERT INTO feedback (app_id, number, type, text, lang, cost_cents, created_at, updated_at, last_activity_at)
       VALUES ('inventory', 1, 'idea', 'x', 'en', 5000, 1, 1, 1)`,
    ).run();
    const cost = await json<Cost>(
      await call('POST', '/admin/costs', { body: { date: '2026-11-02', categoryId: maintenance!.id, description: ' Domain renewal ', amountCents: 1299 } }),
      201,
    );
    expect(cost).toMatchObject({ date: '2026-11-02', description: 'Domain renewal', amountCents: 1299, category: maintenance });
    const older = await json<Cost>(
      await call('POST', '/admin/costs', { body: { date: '2026-10-01', categoryId: maintenance!.id, description: 'Server', amountCents: 1 } }),
      201,
    );

    const costs = await json<{ totalCents: number; manual: Cost[] }>(await call('GET', '/costs', { admin: false }));
    expect(costs.totalCents).toBe(5000 + 1299 + 1);
    expect(costs.manual.map((m) => m.id)).toEqual([cost.id, older.id]);
    // Other apps see nothing of it.
    expect((await json<{ manual: Cost[] }>(await call('GET', '/costs', { app: 'money', admin: false }))).manual).toEqual([]);

    expect((await call('DELETE', `/admin/costs/${cost.id}`, { app: 'money' })).status).toBe(404);
    await json(await call('DELETE', `/admin/costs/${cost.id}`));
    const after = await json<{ totalCents: number; manual: Cost[] }>(await call('GET', '/costs', { admin: false }));
    expect(after.totalCents).toBe(5001);
    expect(after.manual.map((m) => m.id)).toEqual([older.id]);
  });

  it('checks the date, the category, the description and the amount', async () => {
    const [maintenance] = await categories();
    const [moneyCategory] = await categories('money');
    const ok = { date: '2026-11-02', categoryId: maintenance!.id, description: 'x', amountCents: 100 };
    const bad: [Record<string, unknown>, string][] = [
      [{ ...ok, date: '2026-02-30' }, 'date'],
      [{ ...ok, date: '2999-01-01' }, 'date'],
      [{ ...ok, date: '02.11.2026' }, 'date'],
      [{ ...ok, categoryId: moneyCategory!.id }, 'categoryId'],
      [{ ...ok, description: '' }, 'description'],
      [{ ...ok, description: 'x'.repeat(101) }, 'description'],
      [{ ...ok, amountCents: 0 }, 'amountCents'],
      [{ ...ok, amountCents: 1.5 }, 'amountCents'],
    ];
    for (const [body, field] of bad) {
      const res = await json<{ error: { details: { field: string } } }>(await call('POST', '/admin/costs', { body }), 400);
      expect(res.error.details.field, JSON.stringify(body)).toBe(field);
    }
  });
});

describe('editing a manual cost', () => {
  it('replaces every field, keeps its id and moves the total', async () => {
    const [maintenance] = await categories();
    const servers = await json<Category>(await call('POST', '/admin/cost-categories', { body: { emoji: '🖥️', name: 'Hosting' } }), 201);
    const cost = await json<Cost>(
      await call('POST', '/admin/costs', { body: { date: '2026-11-03', categoryId: maintenance!.id, description: 'Domain', amountCents: 1000 } }),
      201,
    );
    const total = async () => (await json<{ totalCents: number }>(await call('GET', '/costs', { admin: false }))).totalCents;
    const before = await total();

    const edited = await json<Cost>(
      await call('PUT', `/admin/costs/${cost.id}`, {
        body: { date: '2026-11-04', categoryId: servers.id, description: ' Server for a year ', amountCents: 2500 },
      }),
    );
    expect(edited).toMatchObject({ id: cost.id, date: '2026-11-04', description: 'Server for a year', amountCents: 2500, category: servers });
    expect(await total()).toBe(before + 1500);
    await json(await call('DELETE', `/admin/costs/${cost.id}`));
  });

  it('checks like a new cost, and only in its own app', async () => {
    const [maintenance] = await categories();
    const [moneyCategory] = await categories('money');
    const ok = { date: '2026-11-02', categoryId: maintenance!.id, description: 'x', amountCents: 100 };
    const cost = await json<Cost>(await call('POST', '/admin/costs', { body: ok }), 201);
    for (const [body, field] of [
      [{ ...ok, date: '2026-02-30' }, 'date'],
      [{ ...ok, categoryId: moneyCategory!.id }, 'categoryId'],
      [{ ...ok, description: ' ' }, 'description'],
      [{ ...ok, description: 'x'.repeat(101) }, 'description'],
      [{ ...ok, amountCents: 0 }, 'amountCents'],
    ] as [Record<string, unknown>, string][]) {
      const res = await json<{ error: { details: { field: string } } }>(await call('PUT', `/admin/costs/${cost.id}`, { body }), 400);
      expect(res.error.details.field, JSON.stringify(body)).toBe(field);
    }
    expect((await call('PUT', `/admin/costs/${cost.id}`, { app: 'money', body: { ...ok, categoryId: moneyCategory!.id } })).status).toBe(404);
    expect((await call('PUT', '/admin/costs/99999', { body: ok })).status).toBe(404);
    const unchanged = (await json<{ manual: Cost[] }>(await call('GET', '/costs', { admin: false }))).manual.find((m) => m.id === cost.id);
    expect(unchanged).toMatchObject({ date: '2026-11-02', description: 'x', amountCents: 100 });
    await json(await call('DELETE', `/admin/costs/${cost.id}`));
  });
});

describe('manual tips', () => {
  it('adds a tip that mixes into the Tips list by its day and counts in the total; delete takes it out', async () => {
    await env.DB.batch([
      env.DB.prepare("INSERT INTO tip_sync (app_id, synced_at) VALUES ('inventory', ?)").bind(Date.now()),
      env.DB.prepare("INSERT INTO tips VALUES ('cs_a', 'inventory', '☕️ Coffee Tip', 289, ?)").bind(Date.UTC(2026, 10, 3, 8)),
      env.DB.prepare("INSERT INTO tips VALUES ('cs_b', 'inventory', '☕️ Coffee Tip', 500, ?)").bind(Date.UTC(2026, 10, 1, 8)),
    ]);
    const tip = await json<TipItem>(
      await call('POST', '/admin/tips', { body: { date: '2026-11-02', emoji: '🍕', title: ' Pizza at the meetup ', amountCents: 1000 } }),
      201,
    );
    expect(tip).toMatchObject({ manual: true, name: '🍕 Pizza at the meetup', emoji: '🍕', title: 'Pizza at the meetup', date: '2026-11-02', amountCents: 1000 });

    const tips = await json<{ totalCents: number; items: TipItem[] }>(await call('GET', '/tips', { admin: false }));
    expect(tips.totalCents).toBe(1789);
    expect(tips.items.map((t) => t.amountCents)).toEqual([289, 1000, 500]);
    expect(tips.items.filter((t) => t.manual).map((t) => t.id)).toEqual([tip.id]);

    await json(await call('DELETE', `/admin/tips/${tip.id}`));
    expect((await json<{ totalCents: number }>(await call('GET', '/tips', { admin: false }))).totalCents).toBe(789);
    expect((await call('DELETE', `/admin/tips/${tip.id}`)).status).toBe(404);
  });

  it('checks the title (max 25), the emoji, the date and the amount', async () => {
    const ok = { date: '2026-11-02', emoji: '🍕', title: 'x', amountCents: 100 };
    for (const [body, field] of [
      [{ ...ok, title: 'x'.repeat(26) }, 'title'],
      [{ ...ok, title: '  ' }, 'title'],
      [{ ...ok, emoji: '🍕🍕' }, 'emoji'],
      [{ ...ok, emoji: 5 }, 'emoji'],
      [{ ...ok, date: '' }, 'date'],
      [{ ...ok, amountCents: -5 }, 'amountCents'],
    ] as [Record<string, unknown>, string][]) {
      const res = await json<{ error: { details: { field: string } } }>(await call('POST', '/admin/tips', { body }), 400);
      expect(res.error.details.field).toBe(field);
    }
    // 25 characters, counted as the user sees them.
    await json(await call('POST', '/admin/tips', { body: { ...ok, title: '🍕'.repeat(25) } }), 201);
  });
});

describe('the emoji is optional', () => {
  it('a tip without one shows only its title; an edit can add or remove it', async () => {
    const base = { date: '2026-11-07', title: 'Thanks from Ana', amountCents: 400 };
    const plain = await json<TipItem>(await call('POST', '/admin/tips', { body: base }), 201);
    expect(plain).toMatchObject({ name: 'Thanks from Ana', emoji: null, title: 'Thanks from Ana' });
    const blank = await json<TipItem>(await call('POST', '/admin/tips', { body: { ...base, emoji: null } }), 201);
    expect(blank.emoji).toBeNull();

    let edited = await json<TipItem>(await call('PUT', `/admin/tips/${plain.id}`, { body: { ...base, emoji: '🎉' } }));
    expect(edited).toMatchObject({ name: '🎉 Thanks from Ana', emoji: '🎉' });
    edited = await json<TipItem>(await call('PUT', `/admin/tips/${plain.id}`, { body: { ...base, emoji: '' } }));
    expect(edited).toMatchObject({ name: 'Thanks from Ana', emoji: null });
    const listed = (await json<{ items: TipItem[] }>(await call('GET', '/tips', { admin: false }))).items.find((t) => t.id === plain.id);
    expect(listed).toMatchObject({ name: 'Thanks from Ana', emoji: null });

    await json(await call('DELETE', `/admin/tips/${plain.id}`));
    await json(await call('DELETE', `/admin/tips/${blank.id}`));
  });

  it('a category without one', async () => {
    const category = await json<{ id: number; emoji: string | null; name: string }>(
      await call('POST', '/admin/cost-categories', { body: { name: 'Design' } }),
      201,
    );
    expect(category).toMatchObject({ emoji: null, name: 'Design' });
    expect((await categories()).find((c) => c.id === category.id)?.emoji).toBeNull();
    const cost = await json<Cost>(
      await call('POST', '/admin/costs', { body: { date: '2026-11-02', categoryId: category.id, description: 'Logo', amountCents: 100 } }),
      201,
    );
    expect(cost.category).toEqual({ id: category.id, emoji: null, name: 'Design' });
    await json(await call('DELETE', `/admin/costs/${cost.id}`));
  });
});

describe('editing a manual tip', () => {
  it('replaces every field with the same checks as a new tip; Stripe tips stay as they are', async () => {
    const ok = { date: '2026-11-05', emoji: '☕️', title: 'Coffee from Max', amountCents: 300 };
    const tip = await json<TipItem>(await call('POST', '/admin/tips', { body: ok }), 201);

    const edited = await json<TipItem>(
      await call('PUT', `/admin/tips/${tip.id}`, { body: { date: '2026-11-06', emoji: '🍕', title: ' Pizza from Max ', amountCents: 1200 } }),
    );
    expect(edited).toMatchObject({ id: tip.id, manual: true, name: '🍕 Pizza from Max', date: '2026-11-06', amountCents: 1200 });
    const listed = (await json<{ items: TipItem[] }>(await call('GET', '/tips', { admin: false }))).items.find((t) => t.id === tip.id);
    expect(listed).toMatchObject({ title: 'Pizza from Max', amountCents: 1200 });

    for (const [body, field] of [
      [{ ...ok, title: 'x'.repeat(26) }, 'title'],
      [{ ...ok, emoji: '☕️☕️' }, 'emoji'],
      [{ ...ok, date: '' }, 'date'],
      [{ ...ok, amountCents: -5 }, 'amountCents'],
    ] as [Record<string, unknown>, string][]) {
      const res = await json<{ error: { details: { field: string } } }>(await call('PUT', `/admin/tips/${tip.id}`, { body }), 400);
      expect(res.error.details.field).toBe(field);
    }
    expect((await call('PUT', `/admin/tips/${tip.id}`, { app: 'money', body: ok })).status).toBe(404);
    // A Stripe tip has no manual id to edit.
    expect((await call('PUT', '/admin/tips/cs_a', { body: ok })).status).toBe(400);
    await json(await call('DELETE', `/admin/tips/${tip.id}`));
  });
});
