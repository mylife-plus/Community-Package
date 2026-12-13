import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it } from 'vitest';

// The admin secrets are test values from vitest.config.ts.
const EMAIL = 'admin@example.com';
const PASSWORD = 'test-password';

const BASE = 'https://example.com/v1';
const T0 = Date.UTC(2026, 9, 1);
const LATER = T0 + 60_000;

type Options = { app?: string; anonId?: string | null; token?: string | null };
type Item = {
  number: number;
  isMine: boolean;
  reacted: boolean;
  reactionCount: number;
  unread: boolean;
  unreadComments: boolean;
  unreadStatus: boolean;
  status: string | null;
};
type Unread = { hasUnread: boolean; count: number; numbers: number[] };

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

async function json<T>(res: Response, status = 200): Promise<T> {
  expect(res.status).toBe(status);
  return (await res.json()) as T;
}

let token = '';
const nextNumber: Record<string, number> = { inventory: 1, spacetime: 1 };

const newId = () => crypto.randomUUID() as string;

async function seed({ author = newId() as string | null, status = null as string | null, app = 'inventory' } = {}) {
  const number = nextNumber[app]!++;
  const row = await env.DB.prepare(
    `INSERT INTO feedback (app_id, number, type, text, lang, author_id, status, created_at, updated_at, last_activity_at)
     VALUES (?1, ?2, 'idea', 'Scan barcodes', 'en', ?3, ?4, ?5, ?5, ?5) RETURNING id`,
  )
    .bind(app, number, author, status, T0)
    .first<{ id: number }>();
  return { id: row!.id, number, author: author ?? '' };
}

async function seedComment(feedbackId: number, { author = null as string | null, at = LATER, deleted = false } = {}) {
  const row = await env.DB.prepare(
    `INSERT INTO comments (feedback_id, author_id, text, lang, created_at, updated_at, deleted_at)
     VALUES (?1, ?2, 'A comment', 'en', ?3, ?3, ?4) RETURNING id`,
  )
    .bind(feedbackId, author, at, deleted ? at : null)
    .first<{ id: number }>();
  return row!.id;
}

async function seedEvent(feedbackId: number, kind: string, at = LATER) {
  await env.DB.prepare('INSERT INTO feedback_events (feedback_id, kind, at) VALUES (?1, ?2, ?3)').bind(feedbackId, kind, at).run();
}

async function detail(number: number, anonId: string | null, app = 'inventory') {
  return json<Item>(await request('GET', `/feedback/${number}`, { anonId, app }));
}

async function unread(anonId: string | null, app = 'inventory') {
  return json<Unread>(await request('GET', '/me/unread', { anonId, app }));
}

async function listNumbers(query: string, anonId: string | null = null, app = 'inventory') {
  const body = await json<{ items: Item[] }>(await request('GET', `/feedback?${query}`, { anonId, app }));
  return body.items.map((item) => item.number);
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
  token = (await json<{ token: string }>(res)).token;
});

describe('GET /v1/feedback with mine and progress', () => {
  it('mine=1 lists only the caller’s own feedback in this app', async () => {
    const me = newId();
    const a = await seed({ author: me });
    await seed();
    const b = await seed({ author: me, status: 'done' });
    await seed({ author: me, app: 'spacetime' });

    expect(await listNumbers('mine=1', me)).toEqual([b.number, a.number]);
    expect(await listNumbers('mine=1&status=done', me)).toEqual([b.number]);
  });

  it('mine=1 without an anonymous ID lists nothing', async () => {
    await seed();
    expect(await listNumbers('mine=1')).toEqual([]);
  });

  it('progress=1 lists only feedback that has a status', async () => {
    const before = await listNumbers('progress=1');
    const planned = await seed({ status: 'planned' });
    await seed();
    const done = await seed({ status: 'done' });
    const after = await listNumbers('progress=1');
    expect(after.slice(0, 2)).toEqual([done.number, planned.number]);
    expect(after.length).toBe(before.length + 2);
    const all = await json<{ items: Item[] }>(await request('GET', '/feedback?progress=1'));
    expect(all.items.every((item) => item.status !== null)).toBe(true);
  });

  it('refuses a bad flag', async () => {
    const res = await request('GET', '/feedback?mine=yes');
    expect(res.status).toBe(400);
    expect(((await res.json()) as { error: { code: string } }).error.code).toBe('bad_request');
  });
});

describe('unread marks', () => {
  it('a comment from someone else makes own feedback unread, for its author only', async () => {
    const f = await seed();
    await seedComment(f.id, { author: newId() });

    const mine = await detail(f.number, f.author);
    expect(mine).toMatchObject({ unread: true, unreadComments: true, unreadStatus: false });
    const someoneElse = await detail(f.number, newId());
    expect(someoneElse).toMatchObject({ unread: false, unreadComments: false, unreadStatus: false });
    expect(await unread(f.author)).toEqual({ hasUnread: true, count: 1, numbers: [f.number] });
  });

  it('own comments, deleted comments and old comments don’t count', async () => {
    const f = await seed();
    await seedComment(f.id, { author: f.author });
    await seedComment(f.id, { author: newId(), deleted: true });
    await seedComment(f.id, { author: newId(), at: T0 - 1 });
    expect(await detail(f.number, f.author)).toMatchObject({ unread: false });
    expect(await unread(f.author)).toEqual({ hasUnread: false, count: 0, numbers: [] });
  });

  it('a comment from the admin counts', async () => {
    const f = await seed();
    const res = await request('POST', `/feedback/${f.number}/comments`, { token }, { text: 'Thanks!' });
    expect(res.status).toBe(201);
    expect(await detail(f.number, f.author)).toMatchObject({ unread: true, unreadComments: true });
  });

  it('a status set by the admin counts; a cleared status doesn’t', async () => {
    const f = await seed();
    const set = await request('PATCH', `/admin/feedback/${f.number}`, { token }, { status: 'planned' });
    expect(set.status).toBe(200);
    expect(await detail(f.number, f.author)).toMatchObject({ unread: true, unreadComments: false, unreadStatus: true });

    const cleared = await request('PATCH', `/admin/feedback/${f.number}`, { token }, { status: null });
    expect(cleared.status).toBe(200);
    expect(await detail(f.number, f.author)).toMatchObject({ unread: false, unreadStatus: false });
  });

  it('opening it (seen) clears the marks until something new comes in', async () => {
    const f = await seed({ status: 'planned' });
    await seedComment(f.id, { author: newId() });
    await seedEvent(f.id, 'planned');
    expect(await detail(f.number, f.author)).toMatchObject({ unreadComments: true, unreadStatus: true });

    expect(await json<{ number: number }>(await request('POST', `/feedback/${f.number}/seen`, { anonId: f.author }))).toEqual({
      number: f.number,
    });
    expect(await detail(f.number, f.author)).toMatchObject({ unread: false, unreadComments: false, unreadStatus: false });
    expect((await unread(f.author)).numbers).not.toContain(f.number);

    // Seen again later: the read mark moves on.
    expect((await request('POST', `/feedback/${f.number}/seen`, { anonId: f.author })).status).toBe(200);

    const future = Date.now() + 60_000;
    await seedComment(f.id, { author: newId(), at: future });
    expect(await detail(f.number, f.author)).toMatchObject({ unread: true, unreadComments: true, unreadStatus: false });
    await env.DB.prepare("UPDATE feedback SET status = 'done' WHERE id = ?1").bind(f.id).run();
    await seedEvent(f.id, 'done', future);
    expect(await detail(f.number, f.author)).toMatchObject({ unread: true, unreadComments: true, unreadStatus: true });
  });

  it('seen by someone else changes nothing', async () => {
    const f = await seed();
    await seedComment(f.id, { author: newId() });
    const other = newId();
    expect((await request('POST', `/feedback/${f.number}/seen`, { anonId: other })).status).toBe(200);
    expect(await detail(f.number, f.author)).toMatchObject({ unread: true });
    const rows = await env.DB.prepare('SELECT COUNT(*) AS n FROM reads WHERE anon_id = ?1').bind(other).first<{ n: number }>();
    expect(rows!.n).toBe(0);
  });

  it('seen needs an anonymous ID and an existing feedback', async () => {
    const f = await seed();
    expect((await request('POST', `/feedback/${f.number}/seen`)).status).toBe(400);
    const missing = await request('POST', '/feedback/99999/seen', { anonId: newId() });
    expect(missing.status).toBe(404);
    expect(((await missing.json()) as { error: { code: string } }).error.code).toBe('not_found');
  });

  it('the list marks unread items in My History', async () => {
    const me = newId();
    const read = await seed({ author: me });
    const news = await seed({ author: me });
    await seedComment(news.id, { author: newId() });
    const body = await json<{ items: Item[] }>(await request('GET', '/feedback?mine=1', { anonId: me }));
    expect(body.items.map((i) => [i.number, i.unread])).toEqual([
      [news.number, true],
      [read.number, false],
    ]);
  });

  it('GET /me/unread counts per app, newest number first, and is empty without an ID', async () => {
    const me = newId();
    const a = await seed({ author: me });
    const b = await seed({ author: me });
    const c = await seed({ author: me, app: 'spacetime' });
    for (const f of [a, b, c]) await seedComment(f.id, { author: newId() });
    expect(await unread(me)).toEqual({ hasUnread: true, count: 2, numbers: [b.number, a.number] });
    expect(await unread(me, 'spacetime')).toEqual({ hasUnread: true, count: 1, numbers: [c.number] });
    expect(await unread(null)).toEqual({ hasUnread: false, count: 0, numbers: [] });
  });
});

describe('POST /v1/me/unlink', () => {
  it('removes the ID from feedback, comments, hearts and read marks in this app only', async () => {
    const me = newId();
    const own = await seed({ author: me });
    const others = await seed();
    const elsewhere = await seed({ author: me, app: 'spacetime' });
    const myComment = await seedComment(others.id, { author: me });
    const elsewhereComment = await seedComment(elsewhere.id, { author: me });
    await seedComment(own.id, { author: newId() });
    for (const f of [own, others]) {
      expect((await request('PUT', `/feedback/${f.number}/reaction`, { anonId: me })).status).toBe(200);
    }
    expect((await request('PUT', `/feedback/${elsewhere.number}/reaction`, { anonId: me, app: 'spacetime' })).status).toBe(200);
    expect((await request('POST', `/feedback/${own.number}/seen`, { anonId: me })).status).toBe(200);

    const res = await request('POST', '/me/unlink', { anonId: me });
    expect(await json<Record<string, number>>(res)).toEqual({ feedback: 1, comments: 1, reactions: 2 });

    const ownAfter = await detail(own.number, me);
    expect(ownAfter).toMatchObject({ isMine: false, reacted: false, reactionCount: 1, unread: false });
    expect(await detail(others.number, me)).toMatchObject({ reacted: false, reactionCount: 1 });
    expect(await listNumbers('mine=1', me)).toEqual([]);
    expect(await unread(me)).toEqual({ hasUnread: false, count: 0, numbers: [] });

    const author = (id: number) =>
      env.DB.prepare('SELECT author_id FROM comments WHERE id = ?1').bind(id).first<{ author_id: string | null }>();
    expect((await author(myComment))!.author_id).toBeNull();
    expect((await author(elsewhereComment))!.author_id).toBe(me);
    const reads = await env.DB.prepare('SELECT COUNT(*) AS n FROM reads WHERE anon_id = ?1').bind(me).first<{ n: number }>();
    expect(reads!.n).toBe(0);
    // Hearts keep counting under IDs that are not UUIDs.
    const stand = await env.DB.prepare('SELECT anon_id FROM reactions WHERE feedback_id = ?1').bind(own.id).first<{ anon_id: string }>();
    expect(stand!.anon_id).toMatch(/^unlinked-[0-9a-f]{32}$/);

    // SpaceTime is untouched.
    expect(await detail(elsewhere.number, me, 'spacetime')).toMatchObject({ isMine: true, reacted: true });
    expect(await listNumbers('mine=1', me, 'spacetime')).toEqual([elsewhere.number]);
  });

  it('deletes ended block rows, and the same ID links new posts again', async () => {
    const me = newId();
    await env.DB.prepare(
      `INSERT INTO blocks (app_id, anon_id, target_type, target_id, reason, until_at, created_at, target_text)
       VALUES ('inventory', ?1, 'feedback', 1, 'hate', ?2, ?2, 'gone')`,
    )
      .bind(me, T0)
      .run();
    await seed({ author: me });
    expect((await request('POST', '/me/unlink', { anonId: me })).status).toBe(200);
    const blocks = await env.DB.prepare('SELECT COUNT(*) AS n FROM blocks WHERE anon_id = ?1').bind(me).first<{ n: number }>();
    expect(blocks!.n).toBe(0);

    const created = await json<Item>(await request('POST', '/feedback', { anonId: me }, { type: 'idea', text: 'Again' }), 201);
    expect(created.isMine).toBe(true);
    expect(await listNumbers('mine=1', me)).toEqual([created.number]);
  });

  it('needs an anonymous ID', async () => {
    const res = await request('POST', '/me/unlink');
    expect(res.status).toBe(400);
  });
});

describe('GET /v1/me/comments', () => {
  type MyComment = { id: number; parentId: number | null; text: string; edited: boolean; createdAt: string; feedback: Item };
  type Page = { items: MyComment[]; nextCursor: string | null };

  async function comment(feedbackId: number, author: string | null, text: string, at: number, parentId: number | null = null) {
    const row = await env.DB.prepare(
      `INSERT INTO comments (feedback_id, parent_id, author_id, text, lang, created_at, updated_at)
       VALUES (?1, ?2, ?3, ?4, 'en', ?5, ?5) RETURNING id`,
    )
      .bind(feedbackId, parentId, author, text, at)
      .first<{ id: number }>();
    return row!.id;
  }

  const mine = (query: string, anonId: string | null, app = 'inventory') =>
    request('GET', `/me/comments${query}`, { anonId, app });

  it('lists only the caller’s own comments and replies in this app, newest first, with their feedback', async () => {
    const me = newId();
    const a = await seed();
    const b = await seed({ author: me });
    const elsewhere = await seed({ app: 'spacetime' });
    const first = await comment(a.id, me, 'Barcode scan works now', T0 + 1);
    const thread = await comment(b.id, newId(), 'Someone else', T0 + 2);
    const reply = await comment(b.id, me, 'My reply', T0 + 3, thread);
    await comment(a.id, me, 'Deleted one', T0 + 4);
    await env.DB.prepare('UPDATE comments SET deleted_at = ?1 WHERE text = ?2').bind(T0 + 5, 'Deleted one').run();
    await comment(elsewhere.id, me, 'Elsewhere', T0 + 6);

    const page = await json<Page>(await mine('', me));
    expect(page.items.map((i) => i.id)).toEqual([reply, first]);
    expect(page.items[0]).toMatchObject({ parentId: thread, text: 'My reply', edited: false });
    expect(page.items[0]!.feedback).toMatchObject({ number: b.number, isMine: true });
    expect(page.items[1]!.feedback.number).toBe(a.number);
    expect(page.nextCursor).toBeNull();

    const oldest = await json<Page>(await mine('?sort=oldest', me));
    expect(oldest.items.map((i) => i.id)).toEqual([first, reply]);
    const searched = await json<Page>(await mine('?q=barc', me));
    expect(searched.items.map((i) => i.id)).toEqual([first]);

    // Unlinked comments are not the caller's any more.
    await request('POST', '/me/unlink', { anonId: me });
    expect((await json<Page>(await mine('', me))).items).toEqual([]);
    expect((await json<Page>(await mine('', me, 'spacetime'))).items.map((i) => i.text)).toEqual(['Elsewhere']);
  });

  it('pages like the lists, without gaps or repeats', async () => {
    const me = newId();
    const f = await seed();
    const ids: number[] = [];
    for (let i = 0; i < 25; i++) ids.push(await comment(f.id, me, `Comment ${i}`, T0 + 100 + (i % 3)));
    const seen: number[] = [];
    let cursor: string | null = null;
    do {
      const page: Page = await json<Page>(await mine(cursor ? `?cursor=${cursor}` : '', me));
      seen.push(...page.items.map((i) => i.id));
      cursor = page.nextCursor;
    } while (cursor);
    expect(seen).toHaveLength(25);
    expect(new Set(seen)).toEqual(new Set(ids));
  });

  it('is empty without an ID, and refuses a bad sort or cursor', async () => {
    expect(await json<Page>(await mine('', null))).toEqual({ items: [], nextCursor: null });
    expect((await mine('?sort=reactions', newId())).status).toBe(400);
    expect((await mine('?cursor=nope', newId())).status).toBe(400);
  });
});
