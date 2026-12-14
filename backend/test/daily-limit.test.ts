import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it } from 'vitest';
import worker from '../src/index';
import { DAILY_WINDOW_MS, DEFAULT_DAILY_POST_LIMIT, dailyPostLimit } from '../src/lib/dailyLimit';

// The admin secrets are test values from vitest.config.ts.
const EMAIL = 'admin@example.com';
const PASSWORD = 'test-password';

const BASE = 'https://example.com/v1';
const HOUR = 60 * 60 * 1000;

/** DAILY_POST_LIMIT in wrangler.example.jsonc, which the tests run on. */
const LIMIT = 5;

type Options = { app?: string; anonId?: string | null; token?: string | null };
type Item = Record<string, unknown> & { number: number };
type ErrorBody = { error: { code: string; message: string; details?: Record<string, unknown> } };

function request(method: string, path: string, { app = 'inventory', anonId = null, token = null }: Options = {}, body?: unknown) {
  const headers: Record<string, string> = { 'X-App-Id': app };
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const url = method === 'POST' || method === 'PATCH' ? `${BASE}${path}?lang=en` : `${BASE}${path}`;
  return exports.default.fetch(url, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

function postFeedback(text: string, options: Options) {
  return request('POST', '/feedback', options, { type: 'idea', text });
}

function postComment(number: number, text: string, options: Options, parentId?: number) {
  return request('POST', `/feedback/${number}/comments`, options, { text, ...(parentId ? { parentId } : {}) });
}

async function newFeedback(text: string, options: Options): Promise<number> {
  const res = await postFeedback(text, options);
  expect(res.status).toBe(201);
  return ((await res.json()) as Item).number;
}

async function newComment(number: number, text: string, options: Options, parentId?: number): Promise<number> {
  const res = await postComment(number, text, options, parentId);
  expect(res.status).toBe(201);
  return ((await res.json()) as { comment: { id: number } }).comment.id;
}

/** Expects [res] to be the daily limit's refusal; returns its `nextAt`. */
async function expectRefused(res: Response): Promise<number> {
  expect(res.status).toBe(429);
  const body = (await res.json()) as ErrorBody;
  expect(body.error.code).toBe('daily_limit');
  expect(body.error.details?.limit).toBe(LIMIT);
  return Date.parse(body.error.details?.nextAt as string);
}

/** The caller's log entries in [app], oldest first. */
async function logTimes(anonId: string, app = 'inventory'): Promise<number[]> {
  const { results } = await env.DB.prepare(
    'SELECT posted_at FROM post_log WHERE app_id = ?1 AND anon_id = ?2 ORDER BY posted_at ASC, id ASC',
  )
    .bind(app, anonId)
    .all<{ posted_at: number }>();
  return results.map((row) => row.posted_at);
}

async function seedLog(anonId: string, times: number[], app = 'inventory') {
  await env.DB.batch(
    times.map((at) =>
      env.DB.prepare('INSERT INTO post_log (app_id, anon_id, posted_at) VALUES (?1, ?2, ?3)').bind(app, anonId, at),
    ),
  );
}

async function runCron() {
  const waits: Promise<unknown>[] = [];
  const ctx = { waitUntil: (p: Promise<unknown>) => waits.push(p), passThroughOnException() {}, props: {} };
  await worker.scheduled!(
    { cron: '*/15 * * * *', scheduledTime: Date.now(), noRetry() {} } as ScheduledController,
    env,
    ctx as unknown as ExecutionContext,
  );
  await Promise.all(waits);
}

let token = '';
let othersFeedback = 0;

beforeAll(async () => {
  await env.DB.batch([
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('inventory', 'Inventory', 1)"),
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('spacetime', 'SpaceTime', 1)"),
  ]);
  const res = await exports.default.fetch(`${BASE}/admin/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: EMAIL, password: PASSWORD }),
  });
  expect(res.status).toBe(200);
  token = ((await res.json()) as { token: string }).token;
  othersFeedback = await newFeedback('Somebody else posted this', { anonId: crypto.randomUUID() });
});

describe('daily post limit', () => {
  it('refuses the 6th post in 24 hours, with the time the next one fits', async () => {
    const anonId = crypto.randomUUID();
    for (let i = 0; i < LIMIT; i++) await newFeedback(`Post ${i}`, { anonId });

    const nextAt = await expectRefused(await postFeedback('One too many', { anonId }));
    const times = await logTimes(anonId);
    expect(times).toHaveLength(LIMIT);
    expect(nextAt).toBe(times[0]! + DAILY_WINDOW_MS);
    // Nothing was saved for the refused post.
    const mine = (await (await request('GET', '/feedback?mine=1', { anonId })).json()) as { items: Item[] };
    expect(mine.items).toHaveLength(LIMIT);
  });

  it('counts feedback, comments and replies together', async () => {
    const anonId = crypto.randomUUID();
    const own = await newFeedback('My feedback', { anonId });
    await newFeedback('My second feedback', { anonId });
    const thread = await newComment(othersFeedback, 'A comment', { anonId });
    await newComment(own, 'A comment on my own', { anonId });
    await newComment(othersFeedback, 'A reply', { anonId }, thread);

    await expectRefused(await postComment(othersFeedback, 'Another comment', { anonId }));
    await expectRefused(await postComment(othersFeedback, 'Another reply', { anonId }, thread));
    await expectRefused(await postFeedback('Another feedback', { anonId }));
  });

  it('never limits the admin, and logs nothing for them', async () => {
    const anonId = crypto.randomUUID();
    for (let i = 0; i < LIMIT + 2; i++) await newFeedback(`Admin post ${i}`, { anonId, token });
    for (let i = 0; i < LIMIT + 2; i++) await newComment(othersFeedback, `Admin comment ${i}`, { anonId, token });
    // The admin may comment without an anonymous ID too.
    await newComment(othersFeedback, 'Admin without an ID', { token });
    expect(await logTimes(anonId)).toEqual([]);
  });

  it('does not count edits and hearts', async () => {
    const anonId = crypto.randomUUID();
    const number = await newFeedback('Post to edit', { anonId });
    const commentId = await newComment(number, 'Comment to edit', { anonId });
    for (let i = 0; i < 3; i++) {
      expect((await request('PATCH', `/feedback/${number}`, { anonId }, { text: `Edited post ${i}` })).status).toBe(200);
      expect((await request('PATCH', `/comments/${commentId}`, { anonId }, { text: `Edited comment ${i}` })).status).toBe(200);
      expect((await request('PUT', `/feedback/${othersFeedback}/reaction`, { anonId })).status).toBe(200);
      expect((await request('DELETE', `/feedback/${othersFeedback}/reaction`, { anonId })).status).toBe(200);
    }
    expect(await logTimes(anonId)).toHaveLength(2);

    for (let i = 2; i < LIMIT; i++) await newFeedback(`Post ${i}`, { anonId });
    await expectRefused(await postFeedback('One too many', { anonId }));
  });

  it('still counts deleted feedback and comments', async () => {
    const anonId = crypto.randomUUID();
    const numbers: number[] = [];
    for (let i = 0; i < 3; i++) numbers.push(await newFeedback(`Post ${i}`, { anonId }));
    const commentIds: number[] = [];
    for (let i = 0; i < 2; i++) commentIds.push(await newComment(othersFeedback, `Comment ${i}`, { anonId }));

    // Deleted by their author, and by the admin.
    expect((await request('DELETE', `/feedback/${numbers[0]}`, { anonId })).status).toBe(200);
    expect((await request('DELETE', `/feedback/${numbers[1]}`, { anonId })).status).toBe(200);
    expect((await request('DELETE', `/feedback/${numbers[2]}`, { token })).status).toBe(200);
    expect((await request('DELETE', `/comments/${commentIds[0]}`, { anonId })).status).toBe(200);
    expect((await request('DELETE', `/comments/${commentIds[1]}`, { token })).status).toBe(200);

    await expectRefused(await postFeedback('After deleting', { anonId }));
    await expectRefused(await postComment(othersFeedback, 'After deleting', { anonId }));
  });

  it('is not reset by unlinking', async () => {
    const anonId = crypto.randomUUID();
    for (let i = 0; i < LIMIT; i++) await newFeedback(`Post ${i}`, { anonId });
    expect((await request('POST', '/me/unlink', { anonId })).status).toBe(200);
    await expectRefused(await postFeedback('After unlinking', { anonId }));
  });

  it('no longer counts posts older than 24 hours', async () => {
    const anonId = crypto.randomUUID();
    const now = Date.now();
    await seedLog(anonId, [now - DAILY_WINDOW_MS - HOUR, now - DAILY_WINDOW_MS - 1, now - 3 * HOUR, now - 2 * HOUR]);

    // Two count, so three more fit.
    for (let i = 0; i < 3; i++) await newFeedback(`Post ${i}`, { anonId });
    const nextAt = await expectRefused(await postFeedback('One too many', { anonId }));
    // The oldest entry that still counts is 3 hours old.
    expect(nextAt).toBe(now - 3 * HOUR + DAILY_WINDOW_MS);
  });

  it('counts per app', async () => {
    const anonId = crypto.randomUUID();
    for (let i = 0; i < LIMIT; i++) await newFeedback(`Post ${i}`, { anonId });
    await expectRefused(await postFeedback('One too many', { anonId }));
    await newFeedback('In another app', { anonId, app: 'spacetime' });
  });

  it('gives the slot back when the post is not saved', async () => {
    const anonId = crypto.randomUUID();
    for (let i = 0; i < LIMIT - 1; i++) await newFeedback(`Post ${i}`, { anonId });

    // A reply to a comment that doesn't exist, and a text that is too long.
    expect((await postComment(othersFeedback, 'Lost reply', { anonId }, 999_999)).status).toBe(400);
    expect((await postFeedback('x'.repeat(101), { anonId })).status).toBe(400);
    expect((await postComment(999_999, 'No such feedback', { anonId })).status).toBe(404);
    expect(await logTimes(anonId)).toHaveLength(LIMIT - 1);

    await newFeedback('Last one that fits', { anonId });
    await expectRefused(await postFeedback('One too many', { anonId }));
  });

  it('waits for the limit-th newest post when the limit was lowered', async () => {
    const anonId = crypto.randomUUID();
    const now = Date.now();
    // Seven posts from when the limit was higher, one an hour.
    const times = Array.from({ length: 7 }, (_, i) => now - (7 - i) * HOUR);
    await seedLog(anonId, times);

    const nextAt = await expectRefused(await postFeedback('One too many', { anonId }));
    // Once the 5th newest is 24 hours old, only 4 count.
    expect(nextAt).toBe(times[2]! + DAILY_WINDOW_MS);
  });

  it('the cron deletes entries once they are 24 hours old', async () => {
    const anonId = crypto.randomUUID();
    const now = Date.now();
    await seedLog(anonId, [now - DAILY_WINDOW_MS - HOUR, now - DAILY_WINDOW_MS - 1, now - HOUR]);

    await runCron();
    expect(await logTimes(anonId)).toEqual([now - HOUR]);
  });
});

describe('dailyPostLimit', () => {
  const withLimit = (value: unknown) => ({ DAILY_POST_LIMIT: value }) as unknown as Env;

  it('reads DAILY_POST_LIMIT as text or as a number', () => {
    expect(dailyPostLimit(env)).toBe(LIMIT);
    expect(dailyPostLimit(withLimit('12'))).toBe(12);
    expect(dailyPostLimit(withLimit(' 3 '))).toBe(3);
    expect(dailyPostLimit(withLimit(8))).toBe(8);
  });

  it('falls back to 5 when it is missing or not a whole number of at least 1', () => {
    for (const value of [undefined, '', '0', 0, '-2', '2.5', 2.5, 'five', null]) {
      expect(dailyPostLimit(withLimit(value))).toBe(DEFAULT_DAILY_POST_LIMIT);
    }
  });
});
