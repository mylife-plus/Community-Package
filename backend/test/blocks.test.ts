import { env, exports } from 'cloudflare:workers';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import worker from '../src/index';
import { MAX_BLOCK_DAYS, MAX_NOTE_LENGTH } from '../src/lib/blocks';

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

function remove(body: unknown, options: Options = {}) {
  return request('POST', '/admin/removals', { token, ...options }, body);
}

async function noticeRows(author: string) {
  const { results } = await env.DB.prepare('SELECT * FROM notices WHERE anon_id = ?1 ORDER BY id').bind(author).all();
  return results as Record<string, unknown>[];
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
    const row = (await blockRows(author))[0]!;
    return { author, feedback, until: row.until_at as number, noticeId: row.notice_id as number };
  }

  function expectBlocked(text: string, author: string, details: Record<string, unknown>) {
    expect(text).not.toContain(author);
    expect(JSON.parse(text)).toEqual({
      error: { code: 'blocked', message: 'You are blocked from posting', details },
    });
  }

  it('cannot post feedback, comments, replies or edit comments in that app', async () => {
    const { author, feedback, until, noticeId } = await blockedAuthor();
    const own = await seedComment(feedback.id, 'Older own comment', { author });
    expect(noticeId).toBe((await noticeRows(author))[0]!.id);
    expect((await noticeRows(author))[0]!.seen_at).toBeNull();
    const details = {
      reason: 'hate',
      until: new Date(until).toISOString(),
      targetType: 'comment',
      targetText: 'Rude words',
      feedbackNumber: feedback.number,
      note: null,
      postedAt: new Date(T0).toISOString(),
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
    // The app showed the notice with the first refusal.
    expect((await noticeRows(author))[0]!.seen_at).not.toBeNull();
  });

  it('cannot heart or take a heart back in that app', async () => {
    const { author, feedback } = await blockedAuthor();
    await env.DB.prepare('INSERT INTO reactions (feedback_id, anon_id, created_at) VALUES (?1, ?2, ?3)')
      .bind(feedback.id, author, T0)
      .run();
    for (const method of ['PUT', 'DELETE']) {
      const res = await request(method, `/feedback/${feedback.number}/reaction`, { anonId: author });
      expect(res.status, method).toBe(403);
      expect(((await res.json()) as ErrorBody).error.code).toBe('blocked');
    }
    const hearts = await env.DB.prepare('SELECT COUNT(*) AS n FROM reactions WHERE feedback_id = ?1 AND anon_id = ?2')
      .bind(feedback.id, author)
      .first<{ n: number }>();
    expect(hearts!.n).toBe(1);
  });

  it('can still read and delete their own comments', async () => {
    const { author, feedback } = await blockedAuthor();
    const own = await seedComment(feedback.id, 'Own comment', { author });
    expect((await request('GET', '/feedback', { anonId: author })).status).toBe(200);
    expect((await request('GET', `/feedback/${feedback.number}/comments`, { anonId: author })).status).toBe(200);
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

describe('POST /v1/admin/removals', () => {
  it('deletes a feedback, leaves its author a notice and blocks them with the note', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Hateful words');
    await fakeVectorize.put('inventory', String(feedback.id), 'Hateful words');

    const before = Date.now();
    const res = await remove({ feedbackNumber: feedback.number, reason: 'hate', note: '  Please stay kind.  ', days: 7 });
    expect(res.status).toBe(200);
    const text = await res.text();
    expect(text).not.toContain(author);
    const body = JSON.parse(text) as { notice: boolean; block: { reason: string; until: string }; feedback: null };
    expect(body).toMatchObject({ notice: true, block: { reason: 'hate' }, feedback: null });
    const until = Date.parse(body.block.until);
    expect(until).toBeGreaterThanOrEqual(before + 7 * DAY);
    expect(until).toBeLessThanOrEqual(Date.now() + 7 * DAY);

    expect((await request('GET', `/feedback/${feedback.number}`)).status).toBe(404);
    const notices = await noticeRows(author);
    expect(notices).toHaveLength(1);
    expect(notices[0]).toMatchObject({
      app_id: 'inventory',
      target_type: 'feedback',
      feedback_number: feedback.number,
      target_text: 'Hateful words',
      reason: 'hate',
      note: 'Please stay kind.',
      until_at: until,
      seen_at: null,
    });
    expect(await blockRows(author)).toEqual([
      expect.objectContaining({
        target_type: 'feedback',
        target_id: feedback.id,
        target_text: 'Hateful words',
        reason: 'hate',
        until_at: until,
        note: 'Please stay kind.',
        notice_id: notices[0]!.id,
      }),
    ]);

    const post = await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Again' });
    expect(post.status).toBe(403);
    expect(((await post.json()) as ErrorBody).error.details).toMatchObject({ note: 'Please stay kind.' });
    expect((await noticeRows(author))[0]!.seen_at).not.toBeNull();
    await vi.waitFor(async () => {
      if ((await fakeVectorize.stored('inventory')).some((v) => v.id === String(feedback.id))) throw new Error('vector left');
    });
  });

  it('deletes a comment with a notice and no block; the author can still post', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Off topic', { author });
    await seedComment(feedback.id, 'Another comment', { author: BYSTANDER });

    const res = await remove({ commentId: comment, reason: 'unrelated' });
    expect(res.status).toBe(200);
    const body = (await res.json()) as { notice: boolean; block: null; feedback: { number: number; commentCount: number } };
    expect(body).toMatchObject({ notice: true, block: null, feedback: { number: feedback.number, commentCount: 1 } });
    expect(await noticeRows(author)).toEqual([
      expect.objectContaining({
        target_type: 'comment',
        feedback_number: feedback.number,
        target_text: 'Off topic',
        reason: 'unrelated',
        note: null,
        until_at: null,
      }),
    ]);
    expect(await blockRows(author)).toHaveLength(0);
    expect((await request('POST', `/feedback/${feedback.number}/comments`, { anonId: author }, { text: 'On topic' })).status).toBe(201);
  });

  it('keeps a comment with replies as a placeholder', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const thread = await seedComment(feedback.id, 'My phone number', { author });
    await seedComment(feedback.id, 'A reply', { author: BYSTANDER, parentId: thread });

    expect((await remove({ commentId: thread, reason: 'private_info', days: 1 })).status).toBe(200);
    const row = await env.DB.prepare('SELECT text, author_id, deleted_at FROM comments WHERE id = ?1')
      .bind(thread)
      .first<{ text: string; author_id: string | null; deleted_at: number | null }>();
    expect(row).toMatchObject({ text: '', author_id: null });
    expect(row!.deleted_at).not.toBeNull();
    expect((await noticeRows(author))[0]).toMatchObject({ target_text: 'My phone number' });
  });

  it('deletes content without an author with no notice and no block', async () => {
    const adminDevice = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const adminComment = await seedComment(feedback.id, 'Admin here', { author: adminDevice, isAdmin: 1 });
    const unlinked = await seedComment(feedback.id, 'Unlinked', { author: null });
    for (const commentId of [adminComment, unlinked]) {
      const res = await remove({ commentId, reason: 'hate', note: 'Note', days: 3 });
      expect(res.status).toBe(200);
      expect(await res.json()).toMatchObject({ notice: false, block: null });
    }
    const unlinkedFeedback = await seedFeedback(null, 'No author');
    const res = await remove({ feedbackNumber: unlinkedFeedback.number, reason: 'hate', days: 3 });
    expect(await res.json()).toEqual({ notice: false, block: null, feedback: null });

    expect(await noticeRows(adminDevice)).toHaveLength(0);
    expect(await blockRows(adminDevice)).toHaveLength(0);
    const left = await env.DB.prepare('SELECT COUNT(*) AS n FROM comments WHERE feedback_id = ?1').bind(feedback.id).first<{ n: number }>();
    expect(left!.n).toBe(0);
    expect((await request('GET', `/feedback/${unlinkedFeedback.number}`)).status).toBe(404);
  });

  it('answers 404 for content of another app or already gone', async () => {
    const author = newAuthor();
    const other = await seedFeedback(author, 'SpaceTime feedback', 'spacetime');
    expect((await remove({ feedbackNumber: other.number, reason: 'hate' })).status).toBe(404);
    expect((await remove({ commentId: 999_999, reason: 'hate' })).status).toBe(404);
    expect(await noticeRows(author)).toHaveLength(0);
  });

  it('needs the admin', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Text');
    const res = await remove({ feedbackNumber: feedback.number, reason: 'hate' }, { token: null, anonId: BYSTANDER });
    expect(res.status).toBe(401);
    expect(await noticeRows(author)).toHaveLength(0);
  });

  it('checks the target, reason, note and days', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Text');
    const target = { feedbackNumber: feedback.number, reason: 'hate' };
    const cases: [unknown, Record<string, unknown>][] = [
      [{ reason: 'hate' }, { field: 'target' }],
      [{ feedbackNumber: feedback.number }, { field: 'reason' }],
      [{ ...target, reason: 'spam' }, { field: 'reason' }],
      [{ ...target, note: 5 }, { field: 'note' }],
      [{ ...target, note: 'x'.repeat(MAX_NOTE_LENGTH + 1) }, { field: 'note', maxLength: MAX_NOTE_LENGTH }],
      [{ ...target, note: '👍'.repeat(MAX_NOTE_LENGTH + 1) }, { field: 'note', maxLength: MAX_NOTE_LENGTH }],
      [{ ...target, days: 0 }, { field: 'days' }],
      [{ ...target, days: MAX_BLOCK_DAYS + 1 }, { field: 'days' }],
      [{ ...target, days: '3' }, { field: 'days' }],
    ];
    for (const [body, details] of cases) {
      const res = await remove(body);
      expect(res.status, JSON.stringify(body)).toBe(400);
      expect(((await res.json()) as ErrorBody).error.details, JSON.stringify(body)).toEqual(details);
    }
    expect(await noticeRows(author)).toHaveLength(0);
    expect((await request('GET', `/feedback/${feedback.number}`)).status).toBe(200);

    // A blank note is no note; a null block is no block; emojis count as one character.
    const res = await remove({ ...target, note: '👍'.repeat(MAX_NOTE_LENGTH), days: null });
    expect(res.status).toBe(200);
    expect((await noticeRows(author))[0]).toMatchObject({ note: '👍'.repeat(MAX_NOTE_LENGTH), until_at: null });
    const other = await seedFeedback(author, 'Other');
    expect((await remove({ feedbackNumber: other.number, reason: 'hate', note: '   ' })).status).toBe(200);
    expect((await noticeRows(author))[1]).toMatchObject({ note: null });
  });
});

describe('the older POST /v1/admin/blocks', () => {
  it('leaves a notice too, without a note', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Spam');
    expect((await block({ feedbackNumber: feedback.number, reason: 'unrelated', days: 2 })).status).toBe(201);
    const notices = await noticeRows(author);
    expect(notices).toEqual([expect.objectContaining({ target_text: 'Spam', reason: 'unrelated', note: null })]);
    expect((await blockRows(author))[0]).toMatchObject({ notice_id: notices[0]!.id, note: null });
  });
});

describe('notices keep the deleted post as it looked', () => {
  async function seedProblem(author: string) {
    const number = nextNumber++;
    const row = await env.DB.prepare(
      `INSERT INTO feedback (app_id, number, type, text, lang, author_id, description, screen_path, steps_json,
         os_version, app_version, device_model, created_at, updated_at, last_activity_at)
       VALUES ('inventory', ?1, 'problem', ?2, 'en', ?3, 'It crashes', 'Inventory > Sell Item', ?4,
         'iOS 18.2', '1.0.7', 'iPhone 15', ?5, ?5, ?5) RETURNING id`,
    )
      .bind(number, 'It crashes\n\n1. Tap plus\n2. Tap save', author, JSON.stringify(['Tap plus', 'Tap save']), T0)
      .first<{ id: number }>();
    return { id: row!.id, number };
  }

  async function unseen(author: string) {
    const res = await request('GET', '/me/notices', { anonId: author });
    return ((await res.json()) as { items: Record<string, unknown>[] }).items;
  }

  it('a Problem: its type, posting time, description, screen, steps and device details', async () => {
    const author = newAuthor();
    const problem = await seedProblem(author);
    expect((await remove({ feedbackNumber: problem.number, reason: 'hate', days: 2 })).status).toBe(200);

    const expected = {
      feedbackType: 'problem',
      postedAt: new Date(T0).toISOString(),
      description: 'It crashes',
      screenPath: 'Inventory > Sell Item',
      steps: ['Tap plus', 'Tap save'],
      osVersion: 'iOS 18.2',
      appVersion: '1.0.7',
      deviceModel: 'iPhone 15',
    };
    expect((await unseen(author))[0]).toMatchObject({ targetType: 'feedback', ...expected });

    // The blocked error carries the same, for the popup on the next post.
    const post = await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Again' });
    expect(post.status).toBe(403);
    expect(((await post.json()) as ErrorBody).error.details).toMatchObject(expected);
  });

  it('an Idea: its type and posting time only', async () => {
    const author = newAuthor();
    const idea = await seedFeedback(author, 'An idea');
    expect((await remove({ feedbackNumber: idea.number, reason: 'unrelated' })).status).toBe(200);
    const [notice] = await unseen(author);
    expect(notice).toMatchObject({ feedbackType: 'idea', postedAt: new Date(T0).toISOString() });
    expect(notice).not.toHaveProperty('steps');
    expect(notice).not.toHaveProperty('description');
  });

  it('a comment: its posting time, no feedback type', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Off topic', { author });
    expect((await remove({ commentId: comment, reason: 'unrelated', days: 1 })).status).toBe(200);
    const [notice] = await unseen(author);
    expect(notice).toMatchObject({ targetType: 'comment', feedbackNumber: feedback.number, postedAt: new Date(T0).toISOString() });
    expect(notice).not.toHaveProperty('feedbackType');

    const post = await request('POST', `/feedback/${feedback.number}/comments`, { anonId: author }, { text: 'Again' });
    expect(((await post.json()) as ErrorBody).error.details).toMatchObject({ postedAt: new Date(T0).toISOString() });
  });

  it('a notice from before it was kept, or one that can\'t be read, has none of it', async () => {
    const author = newAuthor();
    const idea = await seedFeedback(author, 'Old one');
    const other = await seedFeedback(author, 'Broken one');
    expect((await remove({ feedbackNumber: idea.number, reason: 'unrelated' })).status).toBe(200);
    expect((await remove({ feedbackNumber: other.number, reason: 'unrelated' })).status).toBe(200);
    await env.DB.prepare('UPDATE notices SET target_json = NULL WHERE anon_id = ?1 AND target_text = ?2').bind(author, 'Old one').run();
    await env.DB.prepare('UPDATE notices SET target_json = ?2 WHERE anon_id = ?1 AND target_text = ?3')
      .bind(author, '{not json', 'Broken one')
      .run();
    for (const notice of await unseen(author)) {
      expect(notice).not.toHaveProperty('postedAt');
      expect(notice).not.toHaveProperty('feedbackType');
    }
  });
});

describe('/v1/me/notices', () => {
  type Notice = { id: number; targetType: string; feedbackNumber: number; targetText: string; reason: string; note: string | null; until: string | null; createdAt: string };

  async function notices(anonId: string | null, app = 'inventory') {
    const res = await request('GET', '/me/notices', { anonId, app });
    expect(res.status).toBe(200);
    const text = await res.text();
    if (anonId) expect(text).not.toContain(anonId);
    return (JSON.parse(text) as { items: Notice[] }).items;
  }

  it('lists the caller\'s unseen notices in this app, oldest first, until seen', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const first = await seedComment(feedback.id, 'First', { author });
    const second = await seedComment(feedback.id, 'Second', { author });
    const mine = await seedFeedback(author, 'My feedback');
    const elsewhere = await seedFeedback(author, 'Elsewhere', 'spacetime');
    expect((await remove({ commentId: first, reason: 'unrelated', note: 'Stay on topic.' })).status).toBe(200);
    expect((await remove({ commentId: second, reason: 'hate', days: 3 })).status).toBe(200);
    expect((await remove({ feedbackNumber: mine.number, reason: 'private_info', days: 1 })).status).toBe(200);
    expect((await remove({ feedbackNumber: elsewhere.number, reason: 'hate' }, { app: 'spacetime' })).status).toBe(200);
    // The last block has ended: its notice no longer shows an end date.
    await env.DB.prepare('UPDATE notices SET until_at = ?2 WHERE anon_id = ?1 AND target_type = ?3')
      .bind(author, Date.now() - 1, 'feedback')
      .run();

    const items = await notices(author);
    expect(items).toHaveLength(3);
    expect(items[0]).toMatchObject({
      targetType: 'comment',
      feedbackNumber: feedback.number,
      targetText: 'First',
      reason: 'unrelated',
      note: 'Stay on topic.',
      until: null,
    });
    expect(items[1]).toMatchObject({ targetText: 'Second', reason: 'hate', note: null });
    expect(Date.parse(items[1]!.until!)).toBeGreaterThan(Date.now() + 2 * DAY);
    expect(items[2]).toMatchObject({ targetType: 'feedback', feedbackNumber: mine.number, targetText: 'My feedback', until: null });
    expect(Number.isNaN(Date.parse(items[2]!.createdAt))).toBe(false);
    expect(await notices(author, 'spacetime')).toEqual([expect.objectContaining({ targetText: 'Elsewhere' })]);
    expect(await notices(BYSTANDER)).toEqual([]);
    expect(await notices(null)).toEqual([]);

    const seen = await request('POST', `/me/notices/${items[0]!.id}/seen`, { anonId: author });
    expect(seen.status).toBe(200);
    expect(await seen.json()).toEqual({ id: items[0]!.id });
    expect((await request('POST', `/me/notices/${items[0]!.id}/seen`, { anonId: author })).status).toBe(200);
    expect((await notices(author)).map((n) => n.targetText)).toEqual(['Second', 'My feedback']);
  });

  it('marks only the caller\'s own notices in this app', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(author, 'Rude');
    expect((await remove({ feedbackNumber: feedback.number, reason: 'hate' })).status).toBe(200);
    const id = (await notices(author))[0]!.id;
    expect((await request('POST', `/me/notices/${id}/seen`, { anonId: BYSTANDER })).status).toBe(404);
    expect((await request('POST', `/me/notices/${id}/seen`, { anonId: author, app: 'spacetime' })).status).toBe(404);
    expect((await request('POST', `/me/notices/${id}/seen`)).status).toBe(400);
    expect((await request('POST', '/me/notices/abc/seen', { anonId: author })).status).toBe(400);
    expect(await notices(author)).toHaveLength(1);
  });
});

describe('notices and blocks are not kept longer than needed', () => {
  async function seedNotice(author: string, text: string, { seen, until, app = 'inventory' }: { seen: boolean; until: number | null; app?: string }) {
    await env.DB.prepare(
      `INSERT INTO notices (app_id, anon_id, target_type, feedback_number, target_text, reason, note, until_at, created_at, seen_at)
       VALUES (?1, ?2, 'comment', 1, ?3, 'hate', NULL, ?4, ?5, ?6)`,
    )
      .bind(app, author, text, until, T0, seen ? T0 : null)
      .run();
  }

  async function seedBlock(author: string, text: string, until: number, app = 'inventory') {
    await env.DB.prepare(
      `INSERT INTO blocks (app_id, anon_id, target_type, target_id, reason, until_at, created_at, target_text, feedback_number, note)
       VALUES (?1, ?2, 'comment', 1, 'hate', ?3, ?4, ?5, 1, 'A note')`,
    )
      .bind(app, author, until, T0, text)
      .run();
  }

  async function runCron() {
    const waits: Promise<unknown>[] = [];
    const ctx = { waitUntil: (p: Promise<unknown>) => waits.push(p), passThroughOnException() {}, props: {} };
    await worker.scheduled!({ cron: '*/15 * * * *', scheduledTime: Date.now(), noRetry() {} } as ScheduledController, env, ctx as unknown as ExecutionContext);
    await Promise.all(waits);
  }

  it('the cron deletes seen notices once their block, if any, has ended', async () => {
    const author = newAuthor();
    const now = Date.now();
    await seedNotice(author, 'seen, no block', { seen: true, until: null });
    await seedNotice(author, 'seen, block ended', { seen: true, until: now - 1 });
    await seedNotice(author, 'seen, block running', { seen: true, until: now + DAY });
    await seedNotice(author, 'unseen, no block', { seen: false, until: null });
    await seedNotice(author, 'unseen, block ended', { seen: false, until: now - 1 });

    await runCron();
    expect((await noticeRows(author)).map((row) => row.target_text)).toEqual([
      'seen, block running',
      'unseen, no block',
      'unseen, block ended',
    ]);
  });

  it('a notice seen through a refused post goes once the block ends', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Rude words', { author });
    expect((await remove({ commentId: comment, reason: 'hate', days: 2 })).status).toBe(200);
    expect((await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Try' })).status).toBe(403);

    await runCron();
    expect(await noticeRows(author)).toHaveLength(1);
    await env.DB.prepare('UPDATE notices SET until_at = ?2 WHERE anon_id = ?1').bind(author, Date.now() - 1).run();
    await runCron();
    expect(await noticeRows(author)).toHaveLength(0);
  });

  it('unlinking deletes the caller\'s notices in that app; a running block stays', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Rude words', { author });
    expect((await remove({ commentId: comment, reason: 'hate', note: 'Be kind.', days: 7 })).status).toBe(200);
    await seedNotice(author, 'unseen, no block', { seen: false, until: null });
    await seedNotice(author, 'SpaceTime notice', { seen: false, until: null, app: 'spacetime' });
    await seedNotice(BYSTANDER, 'someone else', { seen: false, until: null });

    expect((await request('POST', '/me/unlink', { anonId: author }, {})).status).toBe(200);
    expect((await noticeRows(author)).map((row) => row.target_text)).toEqual(['SpaceTime notice']);
    expect((await noticeRows(BYSTANDER)).map((row) => row.target_text)).toContain('someone else');

    // The block still refuses, with what the popup needs.
    const res = await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Again' });
    expect(res.status).toBe(403);
    expect(((await res.json()) as ErrorBody).error.details).toMatchObject({ targetText: 'Rude words', note: 'Be kind.' });
  });

  it('the cron deletes blocks once they have ended', async () => {
    const author = newAuthor();
    const now = Date.now();
    await seedBlock(author, 'ended', now - DAY);
    await seedBlock(author, 'just ended', now - 1);
    await seedBlock(author, 'running', now + DAY);
    await seedBlock(BYSTANDER, 'someone else, ended', now - 1);

    await runCron();
    expect((await blockRows(author)).map((row) => row.target_text)).toEqual(['running']);
    expect((await blockRows(BYSTANDER)).map((row) => row.target_text)).not.toContain('someone else, ended');
    expect((await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Try' })).status).toBe(403);
  });

  it('a block set by the admin goes with the cron once it ends, and posting works again', async () => {
    const author = newAuthor();
    const feedback = await seedFeedback(BYSTANDER, 'A feedback');
    const comment = await seedComment(feedback.id, 'Rude words', { author });
    expect((await remove({ commentId: comment, reason: 'hate', days: 2 })).status).toBe(200);

    await runCron();
    expect(await blockRows(author)).toHaveLength(1);
    await env.DB.prepare('UPDATE blocks SET until_at = ?2 WHERE anon_id = ?1').bind(author, Date.now() - 1).run();
    await runCron();
    expect(await blockRows(author)).toHaveLength(0);
    expect((await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Back again' })).status).toBe(201);
  });

  it('unlinking deletes the caller\'s ended blocks in that app, never a running one', async () => {
    const author = newAuthor();
    const now = Date.now();
    await seedBlock(author, 'ended', now - DAY);
    await seedBlock(author, 'running', now + DAY);
    await seedBlock(author, 'SpaceTime, ended', now - DAY, 'spacetime');
    await seedBlock(BYSTANDER, 'someone else, ended', now - DAY);

    expect((await request('POST', '/me/unlink', { anonId: author }, {})).status).toBe(200);
    expect((await blockRows(author)).map((row) => row.target_text)).toEqual(['running', 'SpaceTime, ended']);
    expect((await blockRows(BYSTANDER)).map((row) => row.target_text)).toContain('someone else, ended');

    // Unlinking can't end a block early.
    const res = await request('POST', '/feedback', { anonId: author }, { type: 'idea', text: 'Escape' });
    expect(res.status).toBe(403);
    expect(((await res.json()) as ErrorBody).error.details).toMatchObject({ targetText: 'running' });
  });
});
