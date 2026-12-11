import { env, exports } from 'cloudflare:workers';
import { sign } from 'hono/jwt';
import { beforeAll, describe, expect, it, vi } from 'vitest';
import { ApiError } from '../src/lib/errors';
import { login, readAdmin } from '../src/lib/admin';
import { MAX_COST_CENTS, MAX_GITHUB_URL_LENGTH } from '../src/routes/admin';
import { RATE_LIMIT_TEST_TIMEOUT, awaitFreshWindow } from './rate-limit-window';

// The admin secrets are test values from vitest.config.ts.
const EMAIL = 'admin@example.com';
const PASSWORD = 'test-password';

type FakeVectorize = {
  stored(namespace: string): Promise<{ id: string }[]>;
  put(namespace: string, id: string, text: string): Promise<unknown>;
};
const fakeVectorize = env.VECTORIZE as unknown as FakeVectorize;

const BASE = 'https://example.com/v1';
const AUTHOR = '11111111-1111-4111-8111-111111111111';
const OTHER = '22222222-2222-4222-8222-222222222222';
const T0 = Date.UTC(2026, 9, 1);

type Item = Record<string, unknown> & { number: number; status: string | null; commentCount: number };
type Comment = { id: number; text: string; isAdmin: boolean; isMine: boolean; deleted: boolean };

type Options = { app?: string | null; anonId?: string | null; token?: string | null; ip?: string };

function request(method: string, path: string, { app = 'inventory', anonId = null, token = null, ip }: Options = {}, body?: unknown) {
  const headers: Record<string, string> = {};
  if (app) headers['X-App-Id'] = app;
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (token) headers.Authorization = `Bearer ${token}`;
  if (ip) headers['CF-Connecting-IP'] = ip;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  return exports.default.fetch(`${BASE}${path}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

function loginRequest(body: unknown, ip?: string) {
  return request('POST', '/admin/login', { app: null, ip }, body);
}

let token = '';

async function patch(number: number, body: unknown, options: Options = {}) {
  return request('PATCH', `/admin/feedback/${number}`, { token, ...options }, body);
}

async function patched(number: number, body: unknown): Promise<Item> {
  const res = await patch(number, body);
  expect(res.status).toBe(200);
  return (await res.json()) as Item;
}

async function row(number: number, app = 'inventory') {
  return env.DB.prepare(
    'SELECT id, status, cost_cents, github_url, last_activity_at, updated_at FROM feedback WHERE app_id = ?1 AND number = ?2',
  )
    .bind(app, number)
    .first<{
      id: number;
      status: string | null;
      cost_cents: number | null;
      github_url: string | null;
      last_activity_at: number;
      updated_at: number;
    }>();
}

async function events(number: number) {
  const res = await request('GET', `/feedback/${number}/timeline`);
  expect(res.status).toBe(200);
  const { items } = (await res.json()) as { items: { kind: string; at: string }[] };
  return items;
}

async function seedComment(number: number, text: string, { parentId = null as number | null, author = OTHER as string | null } = {}) {
  const feedback = await row(number);
  const result = await env.DB.prepare(
    `INSERT INTO comments (feedback_id, parent_id, author_id, is_admin, text, lang, created_at, updated_at)
     VALUES (?1, ?2, ?3, 0, ?4, 'en', ?5, ?5) RETURNING id`,
  )
    .bind(feedback!.id, parentId, author, text, T0)
    .first<{ id: number }>();
  await env.DB.prepare(
    `UPDATE feedback SET comment_count = (SELECT COUNT(*) FROM comments c WHERE c.feedback_id = feedback.id AND c.deleted_at IS NULL)
     WHERE id = ?1`,
  )
    .bind(feedback!.id)
    .run();
  return result!.id;
}

beforeAll(async () => {
  const db = env.DB;
  const insert = db.prepare(
    `INSERT INTO feedback (app_id, number, type, text, lang, author_id, created_at, updated_at, last_activity_at)
     VALUES (?1, ?2, 'idea', ?3, 'en', ?4, ?5, ?5, ?5)`,
  );
  const created = db.prepare(
    `INSERT INTO feedback_events (feedback_id, kind, at)
     SELECT id, 'created', ?3 FROM feedback WHERE app_id = ?1 AND number = ?2`,
  );
  await db.batch([
    db.prepare("INSERT INTO apps (id, name, next_number) VALUES ('inventory', 'Inventory', 21)"),
    db.prepare("INSERT INTO apps (id, name, next_number) VALUES ('spacetime', 'SpaceTime', 2)"),
    ...Array.from({ length: 20 }, (_, i) => insert.bind('inventory', i + 1, `Inventory ${i + 1}`, AUTHOR, T0)),
    ...Array.from({ length: 20 }, (_, i) => created.bind('inventory', i + 1, T0)),
    insert.bind('spacetime', 1, 'SpaceTime 1', AUTHOR, T0),
    created.bind('spacetime', 1, T0),
  ]);
  const res = await loginRequest({ email: EMAIL, password: PASSWORD });
  expect(res.status).toBe(200);
  token = ((await res.json()) as { token: string }).token;
});

describe('POST /v1/admin/login', () => {
  it('returns a token for the right login, without X-App-Id', async () => {
    const res = await loginRequest({ email: EMAIL, password: PASSWORD });
    expect(res.status).toBe(200);
    const body = (await res.json()) as { token: string };
    expect(body.token.split('.')).toHaveLength(3);
    // The token works.
    expect((await patch(20, {}, { token: body.token })).status).toBe(200);
  });

  it('ignores case and spaces around the email, but not in the password', async () => {
    expect((await loginRequest({ email: '  Admin@Example.COM ', password: PASSWORD })).status).toBe(200);
    expect((await loginRequest({ email: EMAIL, password: ` ${PASSWORD}` })).status).toBe(401);
    expect((await loginRequest({ email: EMAIL, password: PASSWORD.toUpperCase() })).status).toBe(401);
  });

  it('answers the same 401 for a wrong email and a wrong password', async () => {
    const wrongPassword = await loginRequest({ email: EMAIL, password: 'nope' });
    const wrongEmail = await loginRequest({ email: 'someone@example.com', password: PASSWORD });
    const expected = { error: { code: 'unauthorized', message: 'Wrong email or password' } };
    expect(wrongPassword.status).toBe(401);
    expect(await wrongPassword.json()).toEqual(expected);
    expect(wrongEmail.status).toBe(401);
    expect(await wrongEmail.json()).toEqual(expected);
  });

  it('rejects a body without email and password', async () => {
    expect((await loginRequest({ email: EMAIL })).status).toBe(400);
    expect((await loginRequest({ email: 1, password: 2 })).status).toBe(400);
    const notJson = await exports.default.fetch(`${BASE}/admin/login`, { method: 'POST', body: 'x' });
    expect(notJson.status).toBe(400);
  });

  it(
    'allows 5 attempts a minute per IP, right or wrong',
    async () => {
      await awaitFreshWindow();
      const ip = '203.0.113.50';
      for (let i = 0; i < 4; i++) {
        expect((await loginRequest({ email: EMAIL, password: 'wrong' }, ip)).status).toBe(401);
      }
      expect((await loginRequest({ email: EMAIL, password: PASSWORD }, ip)).status).toBe(200);
      const limited = await loginRequest({ email: EMAIL, password: PASSWORD }, ip);
      expect(limited.status).toBe(429);
      expect(((await limited.json()) as { error: { code: string } }).error.code).toBe('rate_limited');
      // Another IP is not affected.
      expect((await loginRequest({ email: EMAIL, password: PASSWORD }, '203.0.113.51')).status).toBe(200);
    },
    RATE_LIMIT_TEST_TIMEOUT,
  );
});

describe('admin token', () => {
  it('is required for the admin routes', async () => {
    const res = await patch(20, { status: 'planned' }, { token: null, anonId: AUTHOR });
    expect(res.status).toBe(401);
    expect(await res.json()).toEqual({ error: { code: 'unauthorized', message: 'Admin login required' } });
  });

  it('rejects tokens that are malformed, forged or for another algorithm', async () => {
    const payload = { role: 'admin', fp: 'x', iat: 1 };
    const header = (json: object) => btoa(JSON.stringify(json)).replace(/=+$/, '');
    const forged = [
      'not-a-token',
      `${token}x`,
      await sign(payload, 'another-secret', 'HS256'),
      await sign(payload, env.JWT_SECRET, 'HS256'),
      await sign({ ...payload, role: 'user' }, env.JWT_SECRET, 'HS256'),
      await sign({ role: 'admin', fp: JSON.parse(atob(token.split('.')[1]!)).fp, iat: 1 }, env.JWT_SECRET, 'HS512'),
      `${header({ alg: 'none', typ: 'JWT' })}.${token.split('.')[1]}.`,
    ];
    for (const bad of forged) {
      const res = await patch(20, { status: 'planned' }, { token: bad });
      expect(res.status, bad).toBe(401);
      expect(await res.json()).toEqual({ error: { code: 'unauthorized', message: 'Admin login expired' } });
    }
    expect((await row(20))!.status).toBeNull();
  });

  it('stops working when the email, password or JWT secret changes', async () => {
    const own = await login(env, EMAIL, PASSWORD);
    const header = `Bearer ${own}`;
    expect(await readAdmin(env, header)).toBe(true);
    for (const changed of [
      { ...env, ADMIN_PASSWORD: 'new-password' },
      { ...env, ADMIN_EMAIL: 'new@example.com' },
      { ...env, JWT_SECRET: 'a-new-jwt-secret-that-is-long-enough' },
    ]) {
      await expect(readAdmin(changed, header)).rejects.toMatchObject({ code: 'unauthorized' });
    }
  });

  it('is no admin without a header', async () => {
    expect(await readAdmin(env, undefined)).toBe(false);
  });

  it('fails with server_error when a secret is not set', async () => {
    const spy = vi.spyOn(console, 'error').mockImplementation(() => {});
    const missing = { ...env, JWT_SECRET: '' };
    await expect(login(missing, EMAIL, PASSWORD)).rejects.toBeInstanceOf(ApiError);
    await expect(login(missing, EMAIL, PASSWORD)).rejects.toMatchObject({ code: 'server_error' });
    expect(spy).toHaveBeenCalledWith('admin: ADMIN_EMAIL, ADMIN_PASSWORD or JWT_SECRET is not set');
    spy.mockRestore();
  });

  it('logs no secret or token on a bad login', async () => {
    const spy = vi.spyOn(console, 'error');
    await loginRequest({ email: EMAIL, password: 'wrong' });
    await patch(20, {}, { token: 'a.b.c' });
    const logged = JSON.stringify(spy.mock.calls);
    expect(logged).not.toContain(PASSWORD);
    expect(logged).not.toContain(env.JWT_SECRET);
    spy.mockRestore();
  });
});

describe('PATCH /v1/admin/feedback/:number', () => {
  it('sets a status, adds it to the timeline and counts it as news', async () => {
    const before = Date.now();
    const item = await patched(1, { status: 'planned' });
    expect(item).toMatchObject({ number: 1, status: 'planned', costCents: null, githubUrl: null });
    const saved = await row(1);
    expect(saved!.last_activity_at).toBeGreaterThanOrEqual(before);
    // An admin change is not an edit by the author.
    expect(saved!.updated_at).toBe(T0);
    expect((await events(1)).map((e) => e.kind)).toEqual(['created', 'planned']);
  });

  it('adds nothing when the same status is set again', async () => {
    await patched(2, { status: 'in_progress' });
    const activity = (await row(2))!.last_activity_at;
    await patched(2, { status: 'in_progress' });
    expect((await events(2)).map((e) => e.kind)).toEqual(['created', 'in_progress']);
    expect((await row(2))!.last_activity_at).toBe(activity);
  });

  it('keeps every status change in order', async () => {
    await patched(3, { status: 'planned' });
    await patched(3, { status: 'in_progress' });
    await patched(3, { status: 'done' });
    const items = await events(3);
    expect(items.map((e) => e.kind)).toEqual(['created', 'planned', 'in_progress', 'done']);
    expect(items[0]!.at).toBe(new Date(T0).toISOString());
  });

  it('clears the status without a timeline entry or news', async () => {
    await patched(4, { status: 'done' });
    const activity = (await row(4))!.last_activity_at;
    const item = await patched(4, { status: null });
    expect(item.status).toBeNull();
    expect((await events(4)).map((e) => e.kind)).toEqual(['created', 'done']);
    expect((await row(4))!.last_activity_at).toBe(activity);
  });

  it('sets and clears cost and link, leaving fields that are not sent', async () => {
    await patched(5, { status: 'planned' });
    const activity = (await row(5))!.last_activity_at;
    let item = await patched(5, { costCents: 5000, githubUrl: ' https://github.com/acme/app/issues/90 ' });
    expect(item).toMatchObject({ status: 'planned', costCents: 5000, githubUrl: 'https://github.com/acme/app/issues/90' });
    // Not news, not in the timeline.
    expect((await row(5))!.last_activity_at).toBe(activity);
    expect((await events(5)).map((e) => e.kind)).toEqual(['created', 'planned']);

    item = await patched(5, { costCents: null });
    expect(item).toMatchObject({ status: 'planned', costCents: null, githubUrl: 'https://github.com/acme/app/issues/90' });
    item = await patched(5, { githubUrl: '   ' });
    expect(item.githubUrl).toBeNull();
    item = await patched(5, { costCents: 0 });
    expect(item.costCents).toBe(0);
  });

  it('needs no cost for any status', async () => {
    for (const status of ['planned', 'in_progress', 'done']) {
      const item = await patched(9, { status, costCents: null });
      expect(item).toMatchObject({ status, costCents: null });
      expect(await patched(9, { status })).toMatchObject({ status, costCents: null });
    }
  });

  it('shows the change in the list', async () => {
    await patched(6, { status: 'done', costCents: 1250 });
    const res = await request('GET', '/feedback?status=done');
    const { items } = (await res.json()) as { items: Item[] };
    expect(items.find((i) => i.number === 6)).toMatchObject({ status: 'done', costCents: 1250 });
  });

  it('rejects bad values without changing anything', async () => {
    const bad: [Record<string, unknown>, string][] = [
      [{ status: 'closed' }, 'status'],
      [{ status: 1 }, 'status'],
      [{ costCents: -1 }, 'costCents'],
      [{ costCents: 1.5 }, 'costCents'],
      [{ costCents: '500' }, 'costCents'],
      [{ costCents: MAX_COST_CENTS + 1 }, 'costCents'],
      [{ githubUrl: 'http://github.com/acme/app/issues/1' }, 'githubUrl'],
      [{ githubUrl: 'https://github.com.evil.example/acme' }, 'githubUrl'],
      [{ githubUrl: 'https://gitlab.com/acme/app' }, 'githubUrl'],
      [{ githubUrl: 'https://github.com/' }, 'githubUrl'],
      [{ githubUrl: 'github.com/acme/app' }, 'githubUrl'],
      [{ githubUrl: 'https://github.com/acme app' }, 'githubUrl'],
      [{ githubUrl: 42 }, 'githubUrl'],
      [{ status: 'done', githubUrl: 'nope' }, 'githubUrl'],
    ];
    for (const [body, field] of bad) {
      const res = await patch(7, body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(((await res.json()) as { error: { details: { field: string } } }).error.details.field).toBe(field);
    }
    const long = await patch(7, { githubUrl: `https://github.com/${'a'.repeat(MAX_GITHUB_URL_LENGTH)}` });
    expect(((await long.json()) as { error: { details: unknown } }).error.details).toEqual({
      field: 'githubUrl',
      maxLength: MAX_GITHUB_URL_LENGTH,
    });
    expect(await row(7)).toMatchObject({ status: null, cost_cents: null, github_url: null });
    expect((await events(7)).map((e) => e.kind)).toEqual(['created']);
  });

  it('answers 404 for no feedback and keeps apps apart', async () => {
    expect((await patch(999, { status: 'done' })).status).toBe(404);
    const res = await patch(1, { status: 'done' }, { app: 'spacetime' });
    expect(res.status).toBe(200);
    expect((await row(1, 'spacetime'))!.status).toBe('done');
    expect((await row(1))!.status).toBe('planned');
  });

  it('needs X-App-Id', async () => {
    expect((await patch(1, { status: 'done' }, { app: null })).status).toBe(400);
  });
});

describe('GET /v1/feedback/:number/timeline', () => {
  it('answers 404 for no feedback', async () => {
    expect((await request('GET', '/feedback/999/timeline')).status).toBe(404);
  });

  it('is public', async () => {
    expect(await events(8)).toEqual([{ kind: 'created', at: new Date(T0).toISOString() }]);
  });
});

describe('DELETE /v1/feedback/:number', () => {
  it("refuses other users (the author's own delete is in feedback-edit.test.ts)", async () => {
    expect((await request('DELETE', '/feedback/9', { anonId: OTHER })).status).toBe(403);
    expect((await request('DELETE', '/feedback/9')).status).toBe(400);
    expect(await row(9)).not.toBeNull();
  });

  it('deletes the feedback with everything that belongs to it, also with a status', async () => {
    await patched(10, { status: 'done' });
    const id = (await row(10))!.id;
    const thread = await seedComment(10, 'zebracomment');
    await seedComment(10, 'a reply', { parentId: thread });
    await env.DB.batch([
      env.DB.prepare('INSERT INTO reactions (feedback_id, anon_id, created_at) VALUES (?1, ?2, ?3)').bind(id, OTHER, T0),
      env.DB.prepare('INSERT INTO reads (anon_id, feedback_id, last_seen_at) VALUES (?1, ?2, ?3)').bind(AUTHOR, id, T0),
    ]);
    await fakeVectorize.put('inventory', String(id), 'Inventory 10');

    const res = await request('DELETE', '/feedback/10', { token });
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ number: 10 });

    expect((await request('GET', '/feedback/10')).status).toBe(404);
    for (const table of ['comments', 'reactions', 'feedback_events', 'reads']) {
      const left = await env.DB.prepare(`SELECT COUNT(*) AS n FROM ${table} WHERE feedback_id = ?1`).bind(id).first<{ n: number }>();
      expect(left!.n, table).toBe(0);
    }
    const fts = await env.DB.prepare("SELECT COUNT(*) AS n FROM comments_fts WHERE comments_fts MATCH 'zebracomment'").first<{ n: number }>();
    expect(fts!.n).toBe(0);
    const feedbackFts = await env.DB.prepare("SELECT COUNT(*) AS n FROM feedback_fts WHERE rowid = ?1").bind(id).first<{ n: number }>();
    expect(feedbackFts!.n).toBe(0);
    await vi.waitFor(async () => {
      if ((await fakeVectorize.stored('inventory')).some((v) => v.id === String(id))) throw new Error('vector left');
    });
    // The number is not reused.
    expect((await request('DELETE', '/feedback/10', { token })).status).toBe(404);
  });

  it('keeps apps apart', async () => {
    expect((await request('DELETE', '/feedback/11', { token, app: 'spacetime' })).status).toBe(404);
    expect(await row(11)).not.toBeNull();
  });
});

describe('admin comments', () => {
  it('writes without an anonymous ID, marked as admin', async () => {
    const before = Date.now();
    const res = await request('POST', '/feedback/12/comments?lang=en', { token }, { text: 'From the team' });
    expect(res.status).toBe(201);
    const { comment, feedback } = (await res.json()) as { comment: Comment; feedback: Item };
    expect(comment).toMatchObject({ text: 'From the team', isAdmin: true, isMine: false });
    expect(feedback.commentCount).toBe(1);
    const saved = await env.DB.prepare('SELECT author_id, is_admin FROM comments WHERE id = ?1').bind(comment.id).first();
    expect(saved).toEqual({ author_id: null, is_admin: 1 });
    // News for the author.
    expect((await row(12))!.last_activity_at).toBeGreaterThanOrEqual(before);
  });

  it('keeps the anonymous ID when there is one', async () => {
    const res = await request('POST', '/feedback/12/comments?lang=en', { token, anonId: OTHER }, { text: 'Me again' });
    const { comment } = (await res.json()) as { comment: Comment };
    expect(comment).toMatchObject({ isAdmin: true, isMine: true });
  });

  it('still needs an ID or a token, and a valid token', async () => {
    expect((await request('POST', '/feedback/12/comments?lang=en', {}, { text: 'Hi' })).status).toBe(400);
    expect((await request('POST', '/feedback/12/comments?lang=en', { token: 'a.b.c', anonId: OTHER }, { text: 'Hi' })).status).toBe(401);
  });

  it("edits anyone's comment, which keeps its author", async () => {
    const id = await seedComment(13, 'Original');
    const res = await request('PATCH', `/comments/${id}`, { token }, { text: 'Cleaned up' });
    expect(res.status).toBe(200);
    expect(((await res.json()) as { comment: Comment }).comment).toMatchObject({ text: 'Cleaned up', isAdmin: false });
    const saved = await env.DB.prepare('SELECT author_id, is_admin FROM comments WHERE id = ?1').bind(id).first();
    expect(saved).toEqual({ author_id: OTHER, is_admin: 0 });
    // A user still can't.
    expect((await request('PATCH', `/comments/${id}`, { anonId: AUTHOR }, { text: 'Mine now' })).status).toBe(403);
  });

  it("deletes anyone's comment, keeping a placeholder while it has replies", async () => {
    const thread = await seedComment(14, 'Thread');
    const reply = await seedComment(14, 'Reply', { parentId: thread, author: AUTHOR });
    const lone = await seedComment(14, 'Lone');

    let res = await request('DELETE', `/comments/${thread}`, { token });
    expect(res.status).toBe(200);
    expect(((await res.json()) as { feedback: Item }).feedback.commentCount).toBe(2);
    expect(await env.DB.prepare('SELECT text, deleted_at IS NOT NULL AS deleted FROM comments WHERE id = ?1').bind(thread).first()).toEqual({
      text: '',
      deleted: 1,
    });

    res = await request('DELETE', `/comments/${lone}`, { token });
    expect(((await res.json()) as { feedback: Item }).feedback.commentCount).toBe(1);
    expect(await env.DB.prepare('SELECT id FROM comments WHERE id = ?1').bind(lone).first()).toBeNull();

    // The last reply takes the placeholder with it.
    res = await request('DELETE', `/comments/${reply}`, { token });
    expect(((await res.json()) as { feedback: Item }).feedback.commentCount).toBe(0);
    expect(await env.DB.prepare('SELECT id FROM comments WHERE id IN (?1, ?2)').bind(thread, reply).first()).toBeNull();
  });

  it('answers 404 for a comment of another app', async () => {
    const id = await seedComment(15, 'Inventory comment');
    expect((await request('DELETE', `/comments/${id}`, { token, app: 'spacetime' })).status).toBe(404);
  });
});
