import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it, vi } from 'vitest';

// The admin secrets are test values from vitest.config.ts.
const EMAIL = 'admin@example.com';
const PASSWORD = 'test-password';

type FakeVectorize = {
  stored(namespace: string): Promise<{ id: string; values?: number[] }[]>;
  put(namespace: string, id: string, text: string): Promise<unknown>;
};
const fakeVectorize = env.VECTORIZE as unknown as FakeVectorize;

const BASE = 'https://example.com/v1';
const T0 = Date.UTC(2026, 9, 1);
const OTHER = '22222222-2222-4222-8222-222222222222';

type Options = { app?: string; anonId?: string | null; token?: string | null };
type Item = Record<string, unknown> & { number: number; type: string; text: string; description: string | null };
type ErrorBody = { error: { code: string; details?: Record<string, unknown> } };

function request(method: string, path: string, { app = 'inventory', anonId = null, token = null }: Options = {}, body?: unknown) {
  const headers: Record<string, string> = { 'X-App-Id': app };
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  return exports.default.fetch(`${BASE}${path}${path.includes('?') ? '&' : '?'}lang=en`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

let token = '';
let nextNumber = 1;

async function seed({
  author = crypto.randomUUID() as string | null,
  type = 'idea',
  text = 'Scan barcodes',
  status = null as string | null,
  description = null as string | null,
  steps = null as string[] | null,
  app = 'inventory',
} = {}) {
  const number = nextNumber++;
  const row = await env.DB.prepare(
    `INSERT INTO feedback (app_id, number, type, text, lang, author_id, status, description, steps_json,
       created_at, updated_at, last_activity_at)
     VALUES (?1, ?2, ?3, ?4, 'en', ?5, ?6, ?7, ?8, ?9, ?9, ?9) RETURNING id`,
  )
    .bind(app, number, type, text, author, status, description, steps === null ? null : JSON.stringify(steps), T0)
    .first<{ id: number }>();
  await env.DB.prepare("INSERT INTO feedback_events (feedback_id, kind, at) VALUES (?1, 'created', ?2)").bind(row!.id, T0).run();
  return { id: row!.id, number, author: author ?? '' };
}

async function kinds(number: number, app = 'inventory') {
  const res = await request('GET', `/feedback/${number}/timeline`, { app });
  return ((await res.json()) as { items: { kind: string }[] }).items.map((e) => e.kind);
}

async function dbRow(id: number) {
  return env.DB.prepare('SELECT type, text, description, updated_at, last_activity_at FROM feedback WHERE id = ?1')
    .bind(id)
    .first<{ type: string; text: string; description: string | null; updated_at: number; last_activity_at: number }>();
}

beforeAll(async () => {
  await env.DB.batch([
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('inventory', 'Inventory', 1000)"),
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('spacetime', 'SpaceTime', 1000)"),
  ]);
  const res = await exports.default.fetch(`${BASE}/admin/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: EMAIL, password: PASSWORD }),
  });
  token = ((await res.json()) as { token: string }).token;
});

describe('PATCH /v1/feedback/:number', () => {
  it('lets the author change the type and the text, adds "edited" and re-indexes', async () => {
    const f = await seed({ type: 'idea', text: 'Scan barcodes' });
    const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { type: 'improvement', text: '  Scan QR codes too ' });
    expect(res.status).toBe(200);
    const item = (await res.json()) as Item;
    expect(item).toMatchObject({ number: f.number, type: 'improvement', text: 'Scan QR codes too', isMine: true });
    expect(Date.parse(item.updatedAt as string)).toBeGreaterThan(T0);

    const row = await dbRow(f.id);
    expect(row).toMatchObject({ type: 'improvement', text: 'Scan QR codes too' });
    // An edit is not news for the author's unread dot.
    expect(row!.last_activity_at).toBe(T0);
    expect(await kinds(f.number)).toEqual(['created', 'edited']);
    await vi.waitFor(async () => {
      if (!(await fakeVectorize.stored('inventory')).some((v) => v.id === String(f.id))) throw new Error('not indexed');
    });
    // Full-text search follows the new text.
    const search = await request('GET', '/feedback?q=QR');
    expect(((await search.json()) as { items: Item[] }).items.map((i) => i.number)).toContain(f.number);
  });

  it('changes an Improvement\'s screen, and drops it when it becomes an Idea', async () => {
    const f = await seed({ type: 'improvement', text: 'Bigger totals' });
    const set = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { screenPath: 'Inventory > Sell Items' });
    expect(await set.json()).toMatchObject({ type: 'improvement', screenPath: 'Inventory > Sell Items' });
    // Other edits keep it.
    const text = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { text: 'Much bigger totals' });
    expect(await text.json()).toMatchObject({ screenPath: 'Inventory > Sell Items' });
    const idea = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { type: 'idea' });
    expect(await idea.json()).toMatchObject({ type: 'idea', screenPath: null });
    // An Idea ignores a screen.
    const ignored = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { screenPath: 'Inventory' });
    expect(await ignored.json()).toMatchObject({ screenPath: null });
    expect(await kinds(f.number)).toEqual(['created', 'edited', 'edited', 'edited']);
  });

  it('saving the same values changes nothing and adds no event', async () => {
    const f = await seed({ type: 'idea', text: 'Same' });
    const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { type: 'idea', text: ' Same ' });
    expect(res.status).toBe(200);
    expect((await dbRow(f.id))!.updated_at).toBe(T0);
    expect(await kinds(f.number)).toEqual(['created']);
  });

  it('lets the admin edit any feedback, also with a status', async () => {
    const f = await seed({ type: 'improvement', text: 'Old', status: 'planned' });
    const res = await request('PATCH', `/feedback/${f.number}`, { token }, { type: 'idea', text: 'New' });
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({ type: 'idea', text: 'New', status: 'planned', isMine: false });
    expect(await kinds(f.number)).toEqual(['created', 'edited']);
  });

  it('refuses other users, missing feedback and other apps', async () => {
    const f = await seed();
    const other = await request('PATCH', `/feedback/${f.number}`, { anonId: OTHER }, { text: 'Mine now' });
    expect(other.status).toBe(403);
    expect(((await other.json()) as ErrorBody).error.code).toBe('forbidden');
    expect((await request('PATCH', `/feedback/${f.number}`, {}, { text: 'x' })).status).toBe(400);
    expect((await request('PATCH', '/feedback/999999', { anonId: f.author }, { text: 'x' })).status).toBe(404);
    expect((await request('PATCH', `/feedback/${f.number}`, { app: 'spacetime', anonId: f.author }, { text: 'x' })).status).toBe(404);
    expect((await dbRow(f.id))!.text).toBe('Scan barcodes');
  });

  it('checks the type and the 100-character limit', async () => {
    const f = await seed();
    for (const [body, details] of [
      [{ type: 'problem' }, { field: 'type' }],
      [{ type: 'bug' }, { field: 'type' }],
      [{ text: '   ' }, { field: 'text' }],
      [{ text: 'x'.repeat(101) }, { field: 'text', maxLength: 100 }],
    ] as const) {
      const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(((await res.json()) as ErrorBody).error.details).toEqual(details);
    }
    // 100 emoji are 100 characters.
    expect((await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { text: '👍'.repeat(100) })).status).toBe(200);
  });

  it('keeps a Problem a Problem and rebuilds its text from the description and the steps', async () => {
    const f = await seed({ type: 'problem', text: '1. Tap plus\n2. Save', steps: ['Tap plus', 'Save'] });
    const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { description: ' Nothing is saved ' });
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({
      type: 'problem',
      description: 'Nothing is saved',
      text: 'Nothing is saved\n\n1. Tap plus\n2. Save',
      steps: ['Tap plus', 'Save'],
    });


    for (const body of [{ type: 'idea' }, { type: 'idea', text: 'Now an idea' }]) {
      const bad = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, body);
      expect(bad.status).toBe(400);
      expect(((await bad.json()) as ErrorBody).error.details).toEqual({ field: 'type' });
    }
    const tooLong = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { description: 'x'.repeat(101) });
    expect(((await tooLong.json()) as ErrorBody).error.details).toEqual({ field: 'description', maxLength: 100 });
    expect(await kinds(f.number)).toEqual(['created', 'edited']);
  });

  it('lets the author change a Problem\'s steps and screen, re-indexing the rebuilt text', async () => {
    const f = await seed({
      type: 'problem',
      text: 'It crashes\n\n1. Tap plus',
      description: 'It crashes',
      steps: ['Tap plus'],
    });
    await env.DB.prepare(
      "UPDATE feedback SET screen_path = 'Inventory > Sell Items', os_version = 'iOS 18.1', device_model = 'iPhone 15' WHERE id = ?1",
    )
      .bind(f.id)
      .run();
    const res = await request(
      'PATCH',
      `/feedback/${f.number}`,
      { anonId: f.author },
      {
        description: 'It freezes',
        steps: [' Open an item ', 'Tap save'],
        screenPath: ' Inventory > Edit Item ',
        osVersion: 'Android 15',
        deviceModel: 'Pixel 9',
      },
    );
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({
      type: 'problem',
      description: 'It freezes',
      steps: ['Open an item', 'Tap save'],
      screenPath: 'Inventory > Edit Item',
      text: 'It freezes\n\n1. Open an item\n2. Tap save',
      // The device details stay as posted.
      osVersion: 'iOS 18.1',
      deviceModel: 'iPhone 15',
    });
    expect(await kinds(f.number)).toEqual(['created', 'edited']);
    await vi.waitFor(async () => {
      if (!(await fakeVectorize.stored('inventory')).some((v) => v.id === String(f.id))) throw new Error('not indexed');
    });
    const search = await request('GET', '/feedback?q=freezes');
    expect(((await search.json()) as { items: Item[] }).items.map((i) => i.number)).toContain(f.number);

    // A blank screen clears it; leaving the steps out keeps them.
    const cleared = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { screenPath: '  ' });
    expect(await cleared.json()).toMatchObject({ screenPath: null, steps: ['Open an item', 'Tap save'] });
  });

  it('checks a Problem\'s steps and screen like on create', async () => {
    const f = await seed({
      type: 'problem',
      text: 'It crashes\n\n1. Tap plus',
      description: 'It crashes',
      steps: ['Tap plus'],
    });
    for (const [body, details] of [
      [{ steps: [] }, { field: 'steps' }],
      [{ steps: 'Tap plus' }, { field: 'steps' }],
      [{ steps: Array(11).fill('Step') }, { field: 'steps' }],
      [{ steps: ['Tap plus', '  '] }, { field: 'steps', index: 1 }],
      [{ steps: ['x'.repeat(501)] }, { field: 'steps', index: 0, maxLength: 500 }],
      [{ screenPath: 'x'.repeat(301) }, { field: 'screenPath', maxLength: 300 }],
      [{ screenPath: 5 }, { field: 'screenPath' }],
    ] as const) {
      const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(((await res.json()) as ErrorBody).error.details, JSON.stringify(body)).toEqual(details);
    }
    expect(await dbRow(f.id)).toMatchObject({ description: 'It crashes', text: 'It crashes\n\n1. Tap plus' });
    expect(await kinds(f.number)).toEqual(['created']);
    // 10 steps of 500 characters are fine.
    const full = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { steps: Array(10).fill('y'.repeat(500)) });
    expect(full.status).toBe(200);
  });

  it('needs "What went wrong?" before an older Problem without one changes', async () => {
    const f = await seed({ type: 'problem', text: '1. Tap plus', steps: ['Tap plus'] });
    const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { steps: ['Tap minus'] });
    expect(res.status).toBe(400);
    expect(((await res.json()) as ErrorBody).error.details).toEqual({ field: 'description' });
    const ok = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { description: 'Wrong count', steps: ['Tap minus'] });
    expect(await ok.json()).toMatchObject({ text: 'Wrong count\n\n1. Tap minus' });
  });

  it('refuses to clear a Problem description with 400', async () => {
    const f = await seed({
      type: 'problem',
      text: 'It crashes\n\n1. Tap plus',
      description: 'It crashes',
      steps: ['Tap plus'],
    });
    for (const description of ['', '   ', null]) {
      const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { description });
      expect(res.status, JSON.stringify(description)).toBe(400);
      expect(((await res.json()) as ErrorBody).error).toEqual({
        code: 'bad_request',
        message: 'A Problem needs a description',
        details: { field: 'description' },
      });
    }
    expect(await dbRow(f.id)).toMatchObject({ description: 'It crashes', text: 'It crashes\n\n1. Tap plus' });
    expect(await kinds(f.number)).toEqual(['created']);
  });

  it('is refused for a blocked author', async () => {
    const f = await seed();
    await env.DB.prepare(
      `INSERT INTO blocks (app_id, anon_id, target_type, target_id, reason, until_at, created_at, target_text, feedback_number)
       VALUES ('inventory', ?1, 'comment', 1, 'hate', ?2, ?3, 'Rude', 1)`,
    )
      .bind(f.author, Date.now() + 60_000, Date.now())
      .run();
    const res = await request('PATCH', `/feedback/${f.number}`, { anonId: f.author }, { text: 'Edited' });
    expect(res.status).toBe(403);
    expect(((await res.json()) as ErrorBody).error.code).toBe('blocked');
    // Deleting still works.
    expect((await request('DELETE', `/feedback/${f.number}`, { anonId: f.author })).status).toBe(200);
  });
});

describe('DELETE /v1/feedback/:number by the author', () => {
  it('deletes own feedback without a status, with its vector', async () => {
    const f = await seed();
    await fakeVectorize.put('inventory', String(f.id), 'Scan barcodes');
    const res = await request('DELETE', `/feedback/${f.number}`, { anonId: f.author });
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ number: f.number });
    expect(await dbRow(f.id)).toBeNull();
    await vi.waitFor(async () => {
      if ((await fakeVectorize.stored('inventory')).some((v) => v.id === String(f.id))) throw new Error('vector left');
    });
  });

  it('keeps feedback that has a status', async () => {
    const f = await seed({ status: 'in_progress' });
    const res = await request('DELETE', `/feedback/${f.number}`, { anonId: f.author });
    expect(res.status).toBe(403);
    expect(((await res.json()) as ErrorBody).error).toMatchObject({ code: 'forbidden', details: { field: 'status' } });
    expect(await dbRow(f.id)).not.toBeNull();
    // The admin still can.
    expect((await request('DELETE', `/feedback/${f.number}`, { token })).status).toBe(200);
  });

  it('refuses someone else, and answers 404 when it is gone', async () => {
    const f = await seed();
    const res = await request('DELETE', `/feedback/${f.number}`, { anonId: OTHER });
    expect(res.status).toBe(403);
    expect(((await res.json()) as ErrorBody).error.details).toBeUndefined();
    expect((await request('DELETE', '/feedback/999999', { anonId: f.author })).status).toBe(404);
    const unlinked = await seed({ author: null });
    expect((await request('DELETE', `/feedback/${unlinked.number}`, { anonId: OTHER })).status).toBe(403);
  });
});
