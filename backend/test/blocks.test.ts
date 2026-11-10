import { env, exports } from 'cloudflare:workers';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { MAX_BLOCK_DAYS } from '../src/lib/blocks';

// The admin secrets are test values from vitest.config.ts.
const EMAIL = 'admin@example.com';
const PASSWORD = 'test-password';

type FakeVectorize = {
  stored(namespace: string): Promise<{ id: string }[]>;
  put(namespace: string, id: string, text: string): Promise<unknown>;
};
const fakeVectorize = env.VECTORIZE as unknown as FakeVectorize;

const BASE = 'https://example.com/v1';
const T0 = Date.UTC(2026, 9, 1);
const DAY = 24 * 60 * 60 * 1000;

// A fresh author per test, so blocks from one test never reach another.
let authorCount = 0;
function newAuthor(): string {
  authorCount += 1;
  return `33333333-3333-4333-8333-${String(authorCount).padStart(12, '0')}`;
}
const BYSTANDER = '44444444-4444-4444-8444-444444444444';

type Options = { app?: string; anonId?: string | null; token?: string | null };

function request(method: string, path: string, { app = 'inventory', anonId = null, token = null }: Options = {}, body?: unknown) {
  const headers: Record<string, string> = { 'X-App-Id': app };
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  // Writes carry the writer's language, as the app sends it.
  const url = method === 'POST' || method === 'PATCH' ? `${BASE}${path}?lang=en` : `${BASE}${path}`;
  return exports.default.fetch(url, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

let token = '';
let nextNumber = 1;

async function seedFeedback(author: string | null, text: string, app = 'inventory') {
  const number = nextNumber++;
  const row = await env.DB.prepare(
    `INSERT INTO feedback (app_id, number, type, text, lang, author_id, created_at, updated_at, last_activity_at)
     VALUES (?1, ?2, 'idea', ?3, 'en', ?4, ?5, ?5, ?5) RETURNING id`,
  )
    .bind(app, number, text, author, T0)
    .first<{ id: number }>();
  return { id: row!.id, number };
}

async function seedComment(
  feedbackId: number,
  text: string,
  { author = null as string | null, parentId = null as number | null, isAdmin = 0 } = {},
) {
  const row = await env.DB.prepare(
    `INSERT INTO comments (feedback_id, parent_id, author_id, is_admin, text, lang, created_at, updated_at)
     VALUES (?1, ?2, ?3, ?4, ?5, 'en', ?6, ?6) RETURNING id`,
  )
    .bind(feedbackId, parentId, author, isAdmin, text, T0)
    .first<{ id: number }>();
  await env.DB.prepare(
    `UPDATE feedback SET comment_count = (SELECT COUNT(*) FROM comments c WHERE c.feedback_id = feedback.id AND c.deleted_at IS NULL)
     WHERE id = ?1`,
  )
    .bind(feedbackId)
    .run();
  return row!.id;
}

function block(body: unknown, options: Options = {}) {
  return request('POST', '/admin/blocks', { token, ...options }, body);
}

async function blockRows(author: string) {
  const { results } = await env.DB.prepare('SELECT * FROM blocks WHERE anon_id = ?1 ORDER BY id').bind(author).all();
  return results as Record<string, unknown>[];
}

type ErrorBody = { error: { code: string; message: string; details?: Record<string, unknown> } };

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
  expect(res.status).toBe(200);
  token = ((await res.json()) as { token: string }).token;
});

beforeEach(() => {
  vi.useRealTimers();
});

describe('POST /v1/admin/blocks on a comment', () => {
  it('blocks the author, deletes the comment and returns the new count, without the author ID', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Call me at 0170 1234567', { author });
    await seedComment(feedback.id, 'Another comment', { author: BYSTANDER });

    const before = Date.now();
    const res = await block({ commentId: comment, reason: 'private_info', days: 7 });
    expect(res.status).toBe(201);
    const text = await res.text();
    expect(text).not.toContain(author);
    const body = JSON.parse(text) as { block: { reason: string; until: string }; feedback: { number: number; commentCount: number } };
    expect(body.block.reason).toBe('private_info');
    const until = Date.parse(body.block.until);
    expect(until).toBeGreaterThanOrEqual(before + 7 * DAY);
    expect(until).toBeLessThanOrEqual(Date.now() + 7 * DAY);
    expect(body.feedback.number).toBe(feedback.number);
    expect(body.feedback.commentCount).toBe(1);

    const gone = await env.DB.prepare('SELECT COUNT(*) AS n FROM comments WHERE id = ?1').bind(comment).first<{ n: number }>();
    expect(gone!.n).toBe(0);
    const rows = await blockRows(author);
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({
      app_id: 'inventory',
      target_type: 'comment',
      target_id: comment,
      target_text: 'Call me at 0170 1234567',
      feedback_number: feedback.number,
      reason: 'private_info',
      until_at: until,
    });
  });

  it('keeps a comment with replies as a "Comment deleted" placeholder', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const thread = await seedComment(feedback.id, 'Off topic thread', { author });
    await seedComment(feedback.id, 'A reply', { author: BYSTANDER, parentId: thread });

    const res = await block({ commentId: thread, reason: 'unrelated', days: 1 });
    expect(res.status).toBe(201);
    expect(((await res.json()) as { feedback: { commentCount: number } }).feedback.commentCount).toBe(1);
    const row = await env.DB.prepare('SELECT text, author_id, deleted_at FROM comments WHERE id = ?1')
      .bind(thread)
      .first<{ text: string; author_id: string | null; deleted_at: number | null }>();
    expect(row).toMatchObject({ text: '', author_id: null });
    expect(row!.deleted_at).not.toBeNull();
    expect((await blockRows(author))[0]).toMatchObject({ target_text: 'Off topic thread' });
  });

  it('refuses comments without an author: admin comments and unlinked ones', async () => {
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const adminComment = await seedComment(feedback.id, 'Admin here', { author: BYSTANDER, isAdmin: 1 });
    const unlinked = await seedComment(feedback.id, 'Unlinked', { author: null });
    for (const commentId of [adminComment, unlinked]) {
      const res = await block({ commentId, reason: 'hate', days: 3 });
      expect(res.status).toBe(400);
      expect(((await res.json()) as ErrorBody).error.details).toEqual({ field: 'author' });
    }
    const left = await env.DB.prepare('SELECT COUNT(*) AS n FROM comments WHERE feedback_id = ?1').bind(feedback.id).first<{ n: number }>();
    expect(left!.n).toBe(2);
  });

  it('answers 404 for a comment in another app, a deleted one or a missing one', async () => {
    const author = newAuthor();
    const other = await seedFeedback(BYSTANDER, 'SpaceTime feedback', 'spacetime');
    const inOtherApp = await seedComment(other.id, 'Elsewhere', { author });
    expect((await block({ commentId: inOtherApp, reason: 'hate', days: 3 })).status).toBe(404);
    expect((await block({ commentId: 999_999, reason: 'hate', days: 3 })).status).toBe(404);
    expect(await blockRows(author)).toHaveLength(0);
  });
});

describe('POST /v1/admin/blocks on a feedback', () => {
  it('blocks the author, deletes the feedback and its vector, and keeps the text', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Hateful words');
    await seedComment(feedback.id, 'A comment', { author: BYSTANDER });
    await fakeVectorize.put('inventory', String(feedback.id), 'Hateful words');

    const res = await block({ feedbackNumber: feedback.number, reason: 'hate', days: MAX_BLOCK_DAYS });
    expect(res.status).toBe(201);
    const text = await res.text();
    expect(text).not.toContain(author);
    expect(JSON.parse(text)).toMatchObject({ block: { reason: 'hate' }, feedback: null });

    expect((await request('GET', `/feedback/${feedback.number}`)).status).toBe(404);
    const comments = await env.DB.prepare('SELECT COUNT(*) AS n FROM comments WHERE feedback_id = ?1').bind(feedback.id).first<{ n: number }>();
    expect(comments!.n).toBe(0);
    expect((await blockRows(author))[0]).toMatchObject({
      target_type: 'feedback',
      target_id: feedback.id,
      target_text: 'Hateful words',
      feedback_number: feedback.number,
    });
    await vi.waitFor(async () => {
      if ((await fakeVectorize.stored('inventory')).some((v) => v.id === String(feedback.id))) throw new Error('vector left');
    });
  });

  it('refuses unlinked feedback and feedback of another app', async () => {
    const unlinked = await seedFeedback(null, 'No author');
    const res = await block({ feedbackNumber: unlinked.number, reason: 'hate', days: 3 });
    expect(res.status).toBe(400);
    expect((await request('GET', `/feedback/${unlinked.number}`)).status).toBe(200);

    const other = await seedFeedback(newAuthor(), 'SpaceTime feedback', 'spacetime');
    expect((await block({ feedbackNumber: other.number, reason: 'hate', days: 3 })).status).toBe(404);
  });
});

describe('the admin\'s own feedback', () => {
  it('is marked when posted while signed in, and can\'t be blocked', async () => {
    const adminDevice = newAuthor();
    const res = await request('POST', '/feedback', { anonId: adminDevice, token }, { type: 'idea', text: 'From the admin' });
    expect(res.status).toBe(201);
    const item = (await res.json()) as { number: number; isAdmin: boolean };
    expect(item.isAdmin).toBe(true);

    const blocked = await block({ feedbackNumber: item.number, reason: 'hate', days: 3 });
    expect(blocked.status).toBe(400);
    expect(((await blocked.json()) as ErrorBody).error.details).toEqual({ field: 'author' });
    expect(await blockRows(adminDevice)).toHaveLength(0);
    expect((await request('GET', `/feedback/${item.number}`)).status).toBe(200);
  });

  it('is not marked for users', async () => {
    const res = await request('POST', '/feedback', { anonId: newAuthor() }, { type: 'idea', text: 'From a user' });
    expect(((await res.json()) as { isAdmin: boolean }).isAdmin).toBe(false);
  });
});

describe('POST /v1/admin/blocks input', () => {
  it('needs the admin', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Text');
    const res = await block({ feedbackNumber: feedback.number, reason: 'hate', days: 3 }, { token: null, anonId: BYSTANDER });
    expect(res.status).toBe(401);
    expect(await blockRows(author)).toHaveLength(0);
  });

  it('checks the target, reason and days', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Text');
    const target = { feedbackNumber: feedback.number };
    const cases: [unknown, string][] = [
      [{ reason: 'hate', days: 3 }, 'target'],
      [{ feedbackNumber: feedback.number, commentId: 1, reason: 'hate', days: 3 }, 'target'],
      [{ feedbackNumber: '1', reason: 'hate', days: 3 }, 'target'],
      [{ commentId: 0, reason: 'hate', days: 3 }, 'target'],
      [{ ...target, reason: 'spam', days: 3 }, 'reason'],
      [{ ...target, days: 3 }, 'reason'],
      [{ ...target, reason: 'hate', days: 0 }, 'days'],
      [{ ...target, reason: 'hate', days: MAX_BLOCK_DAYS + 1 }, 'days'],
      [{ ...target, reason: 'hate', days: 1.5 }, 'days'],
      [{ ...target, reason: 'hate' }, 'days'],
    ];
    for (const [body, field] of cases) {
      const res = await block(body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(((await res.json()) as ErrorBody).error.details, JSON.stringify(body)).toEqual({ field });
    }
    expect(await blockRows(author)).toHaveLength(0);
    expect((await request('GET', `/feedback/${feedback.number}`)).status).toBe(200);
  });
});

describe('a blocked user', () => {
  async function blockedAuthor(days = 7) {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Rude words', { author });
    expect((await block({ commentId: comment, reason: 'hate', days })).status).toBe(201);
    const until = (await blockRows(author))[0]!.until_at as number;
    return { author, feedback, until };
  }

  function expectBlocked(text: string, author: string, details: Record<string, unknown>) {
    expect(text).not.toContain(author);
    expect(JSON.parse(text)).toEqual({
      error: { code: 'blocked', message: 'You are blocked from posting', details },
    });
  }

  it('cannot post feedback, comments, replies or edit comments in that app', async () => {
    const { author, feedback, until } = await blockedAuthor();
    const own = await seedComment(feedback.id, 'Older own comment', { author });
    const details = {
      reason: 'hate',
      until: new Date(until).toISOString(),
      targetType: 'comment',
      targetText: 'Rude words',
      feedbackNumber: feedback.number,
    };

    const writes: [string, string, unknown][] = [
      ['POST', '/feedback', { type: 'idea', text: 'New idea' }],
      ['POST', '/feedback', { type: 'problem', steps: ['Tap'] }],
      ['POST', `/feedback/${feedback.number}/comments`, { text: 'Again' }],
      ['POST', `/feedback/${feedback.number}/comments`, { text: 'A reply', parentId: own }],
      ['PATCH', `/comments/${own}`, { text: 'Edited' }],
    ];
    for (const [method, path, body] of writes) {
      const res = await request(method, path, { anonId: author }, body);
      expect(res.status, `${method} ${path}`).toBe(403);
      expectBlocked(await res.text(), author, details);
    }
    const left = await env.DB.prepare('SELECT text FROM comments WHERE id = ?1').bind(own).first<{ text: string }>();
    expect(left!.text).toBe('Older own comment');
  });

  it('can still read, heart and delete their own comments', async () => {
    const { author, feedback } = await blockedAuthor();
    const own = await seedComment(feedback.id, 'Own comment', { author });
    expect((await request('GET', '/feedback', { anonId: author })).status).toBe(200);
    expect((await request('PUT', `/feedback/${feedback.number}/reaction`, { anonId: author })).status).toBe(200);
    expect((await request('DELETE', `/comments/${own}`, { anonId: author })).status).toBe(200);
  });

  it('can post in another app, and others can post in this one', async () => {
    const { author, feedback } = await blockedAuthor();
    expect((await request('POST', '/feedback', { app: 'spacetime', anonId: author }, { type: 'idea', text: 'Fine here' })).status).toBe(201);
    expect((await request('POST', `/feedback/${feedback.number}/comments`, { anonId: BYSTANDER }, { text: 'Hi' })).status).toBe(201);
  });

  it('can post again once the block has ended', async () => {
    const { author, feedback } = await blockedAuthor();
    await env.DB.prepare('UPDATE blocks SET until_at = ?2 WHERE anon_id = ?1').bind(author, Date.now() - 1).run();
    expect((await request('POST', `/feedback/${feedback.number}/comments`, { anonId: author }, { text: 'Back' })).status).toBe(201);
  });

  it('sees the block that ends last when there are several', async () => {
    const { author, feedback } = await blockedAuthor(30);
    const second = await seedComment(feedback.id, 'More rude words', { author });
    expect((await block({ commentId: second, reason: 'unrelated', days: 2 })).status).toBe(201);
    const res = await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Try' });
    expect(res.status).toBe(403);
    expect(((await res.json()) as ErrorBody).error.details).toMatchObject({ reason: 'hate', targetText: 'Rude words' });
  });

  it('is never blocked when writing as the admin', async () => {
    const { author, feedback } = await blockedAuthor();
    const res = await request('POST', `/feedback/${feedback.number}/comments`, { anonId: author, token }, { text: 'As admin' });
    expect(res.status).toBe(201);
  });
});
