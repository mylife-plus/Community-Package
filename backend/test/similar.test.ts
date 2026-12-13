import { env, exports } from 'cloudflare:workers';
import { afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import { SIMILAR_MIN_SCORE, SIMILAR_QUERY_K, SIMILAR_TOP_K } from '../src/lib/similar';
import { RATE_LIMIT_TEST_TIMEOUT, awaitFreshWindow } from './rate-limit-window';

// AI and VECTORIZE are the fakes in test/fakes/ai-vectorize-worker.js.
type FakeAi = { embeddedTexts(): Promise<string[]>; failNext(message: string): Promise<void> };
type FakeVectorize = {
  stored(namespace: string): Promise<{ id: string; metadata: Record<string, unknown> }[]>;
  put(namespace: string, id: string, text: string, metadata?: Record<string, unknown>): Promise<unknown>;
};
const fakeAi = env.AI as unknown as FakeAi;
const fakeVectorize = env.VECTORIZE as unknown as FakeVectorize;

const BASE = 'https://example.com/v1';

type Item = Record<string, unknown> & { number: number };

function search(
  text: unknown,
  { app = 'inventory', anonId, ip, type }: { app?: string; anonId?: string; ip?: string; type?: unknown } = {},
) {
  const headers: Record<string, string> = { 'Content-Type': 'application/json', 'X-App-Id': app };
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (ip) headers['CF-Connecting-IP'] = ip;
  return exports.default.fetch(`${BASE}/similar?lang=en`, {
    method: 'POST',
    headers,
    body: JSON.stringify(type === undefined ? { text } : { text, type }),
  });
}

async function create(body: Record<string, unknown>, { app = 'inventory', anonId = crypto.randomUUID() } = {}) {
  const res = await exports.default.fetch(`${BASE}/feedback?lang=en`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-App-Id': app, 'X-Anon-Id': anonId },
    body: JSON.stringify(body),
  });
  expect(res.status).toBe(201);
  return (await res.json()) as Item;
}

async function idOf(app: string, number: number) {
  const row = await env.DB.prepare('SELECT id FROM feedback WHERE app_id = ? AND number = ?')
    .bind(app, number)
    .first<{ id: number }>();
  return row!.id;
}

/** Indexing runs in waitUntil, after the response. */
async function waitForVector(app: string, id: number) {
  await vi.waitFor(async () => {
    const stored = await fakeVectorize.stored(app);
    if (!stored.some((v) => v.id === String(id))) throw new Error('not indexed yet');
  });
}

async function numbers(res: Response) {
  expect(res.status).toBe(200);
  const { items } = (await res.json()) as { items: Item[] };
  return items.map((i) => i.number);
}

beforeAll(async () => {
  await env.DB.batch([
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('inventory', 'Inventory', 1)"),
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('spacetime', 'SpaceTime', 1)"),
    env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('money', 'money', 1)"),
  ]);
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('indexing on create', () => {
  it('saves a vector with the feedback ID, the app as namespace and metadata', async () => {
    const item = await create({ type: 'improvement', text: 'Print receipts on a bluetooth printer' });
    const id = await idOf('inventory', item.number);
    await waitForVector('inventory', id);

    const stored = await fakeVectorize.stored('inventory');
    expect(stored.find((v) => v.id === String(id))?.metadata).toEqual({
      app_id: 'inventory',
      type: 'improvement',
      number: item.number,
    });
    expect(await fakeVectorize.stored('spacetime')).not.toContainEqual(expect.objectContaining({ id: String(id) }));
  });

  it('embeds a Problem by its description and steps', async () => {
    const item = await create({
      type: 'problem',
      description: 'The scanner freezes',
      steps: ['Open the scanner', 'Scan a barcode'],
    });
    const id = await idOf('inventory', item.number);
    await waitForVector('inventory', id);
    expect(await fakeAi.embeddedTexts()).toContain('The scanner freezes\n\n1. Open the scanner\n2. Scan a barcode');
  });

  it('still saves the post when embedding fails', async () => {
    const error = vi.spyOn(console, 'error').mockImplementation(() => {});
    await fakeAi.failNext('model unavailable');
    const item = await create({ type: 'idea', text: 'A widget for the home screen' });

    const detail = await exports.default.fetch(`${BASE}/feedback/${item.number}`, { headers: { 'X-App-Id': 'inventory' } });
    expect(detail.status).toBe(200);
    await vi.waitFor(() => expect(error).toHaveBeenCalledWith('similar: indexing failed', expect.anything()));
  });
});

describe('POST /v1/similar', () => {
  it('finds feedback that shares meaning, best first, from the same app only', async () => {
    const close = await create({ type: 'improvement', text: 'Export the stock list as a CSV file' }, { app: 'money' });
    const closer = await create({ type: 'idea', text: 'Export the stock list as a CSV file for Excel' }, { app: 'money' });
    const unrelated = await create({ type: 'idea', text: 'Dark mode for the settings page' }, { app: 'money' });
    const otherApp = await create({ type: 'idea', text: 'Export the stock list as a CSV file for Excel' }, { app: 'spacetime' });
    for (const [app, item] of [['money', close], ['money', closer], ['money', unrelated], ['spacetime', otherApp]] as const) {
      await waitForVector(app, await idOf(app, item.number));
    }

    const found = await numbers(await search('export stock list as csv for excel', { app: 'money' }));
    expect(found).toEqual([closer.number, close.number]);
  });

  it('returns full cards; reacted and isMine only with an anonymous ID', async () => {
    const anonId = crypto.randomUUID();
    const item = await create({ type: 'improvement', text: 'Group receipts by customer and month' }, { anonId });
    await waitForVector('inventory', await idOf('inventory', item.number));
    await exports.default.fetch(`${BASE}/feedback/${item.number}/reaction`, {
      method: 'PUT',
      headers: { 'X-App-Id': 'inventory', 'X-Anon-Id': anonId },
    });

    const query = 'group receipts by customer and month';
    const withId = (await (await search(query, { anonId })).json()) as { items: Item[] };
    expect(withId.items[0]).toMatchObject({ number: item.number, text: item.text, reacted: true, isMine: true, reactionCount: 1 });
    expect(withId.items[0]).not.toHaveProperty('authorId');

    const withoutId = (await (await search(query)).json()) as { items: Item[] };
    expect(withoutId.items[0]).toMatchObject({ number: item.number, reacted: false, isMine: false, reactionCount: 1 });
  });

  it(`drops matches below ${SIMILAR_MIN_SCORE} and returns at most ${SIMILAR_TOP_K}`, async () => {
    const app = 'spacetime';
    for (let i = 0; i < SIMILAR_TOP_K + 2; i++) {
      const item = await create({ type: 'idea', text: `Repeat calendar events every week ${i}` }, { app });
      await waitForVector(app, await idOf(app, item.number));
    }
    expect(await numbers(await search('repeat calendar events every week', { app }))).toHaveLength(SIMILAR_TOP_K);
    expect(await numbers(await search('nothing in common whatsoever here', { app }))).toEqual([]);
  });

  it(`finds a match scoring 0.667 and drops one scoring 0.625 (the line is ${SIMILAR_MIN_SCORE})`, async () => {
    expect(SIMILAR_MIN_SCORE).toBe(0.65);
    const app = 'money';
    // The fake model scores shared words / sqrt(words × words): 2 of 3 and
    // 3 is about 0.667; 5 of 8 and 8 is 0.625.
    const near = await create({ type: 'idea', text: 'alpha bravo charlie' }, { app });
    const far = await create({ type: 'idea', text: 'hotel india juliet kilo lima mike november sierra' }, { app });
    await waitForVector(app, await idOf(app, near.number));
    await waitForVector(app, await idOf(app, far.number));
    expect(await numbers(await search('alpha bravo foxtrot', { app }))).toEqual([near.number]);
    expect(await numbers(await search('hotel india juliet kilo lima oscar papa quebec', { app }))).toEqual([]);
  });

  it('with a type, finds only feedback of that type', async () => {
    const app = 'spacetime';
    const idea = await create({ type: 'idea', text: 'Share a timeline as a picture with friends' }, { app });
    const improvement = await create({ type: 'improvement', text: 'Share a timeline as a picture with friends' }, { app });
    await waitForVector(app, await idOf(app, idea.number));
    await waitForVector(app, await idOf(app, improvement.number));
    const query = 'share a timeline as a picture with friends';
    expect(await numbers(await search(query, { app, type: 'idea' }))).toEqual([idea.number]);
    expect(await numbers(await search(query, { app, type: 'improvement' }))).toEqual([improvement.number]);
    expect(await numbers(await search(query, { app, type: 'problem' }))).toEqual([]);
    // Without a type (apps before round 3), any type.
    expect((await numbers(await search(query, { app }))).sort()).toEqual([idea.number, improvement.number].sort());
  });

  it(`with a type, reads ${SIMILAR_QUERY_K} matches, so closer posts of other types don't hide one`, async () => {
    const app = 'inventory';
    for (let i = 0; i < SIMILAR_TOP_K + 3; i++) {
      const item = await create({ type: 'improvement', text: `Tag stock items with colour labels ${i}` }, { app });
      await waitForVector(app, await idOf(app, item.number));
    }
    const idea = await create({ type: 'idea', text: 'Tag stock items with colour labels and icons' }, { app });
    await waitForVector(app, await idOf(app, idea.number));
    const query = 'tag stock items with colour labels';
    expect(await numbers(await search(query, { app }))).not.toContain(idea.number);
    expect(await numbers(await search(query, { app, type: 'idea' }))).toEqual([idea.number]);
    const improvements = await numbers(await search(query, { app, type: 'improvement' }));
    expect(improvements).toHaveLength(SIMILAR_TOP_K);
  });

  it.each([['unknown', 'bug'], ['not a string', 3]])('rejects a type that is %s', async (_, type) => {
    const res = await search('a long enough text to search for', { type });
    expect(res.status).toBe(400);
    expect(await res.json()).toMatchObject({ error: { code: 'bad_request', details: { field: 'type' } } });
  });

  it('skips vectors whose feedback is gone', async () => {
    await fakeVectorize.put('inventory', '999999', 'Old reseeded feedback about shelf labels', { app_id: 'inventory' });
    expect(await numbers(await search('old reseeded feedback about shelf labels'))).toEqual([]);
  });

  it('works without an anonymous ID (before the privacy notice)', async () => {
    const res = await search('a long enough text to search for');
    expect(res.status).toBe(200);
  });

  it.each([
    ['too short', 'fourteen chars'],
    ['blank', '                    '],
    ['not a string', 42],
    ['too long', 'x'.repeat(2001)],
  ])('rejects text that is %s', async (_, text) => {
    const res = await search(text);
    expect(res.status).toBe(400);
    expect(await res.json()).toMatchObject({ error: { code: 'bad_request', details: { field: 'text' } } });
  });

  it('counts characters as the user sees them', async () => {
    // 15 emoji are 15 characters, but 30 UTF-16 units.
    expect((await search('👍'.repeat(15))).status).toBe(200);
    expect((await search('👍'.repeat(14))).status).toBe(400);
  });

  it('needs a known app', async () => {
    expect((await search('a long enough text to search for', { app: 'nope' })).status).toBe(400);
  });

  it('answers 503 when the search fails', async () => {
    vi.spyOn(console, 'error').mockImplementation(() => {});
    await fakeAi.failNext('model unavailable');
    const res = await search('a long enough text to search for');
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: { code: 'server_error', message: 'Similar search failed' } });
  });

  it('never stores or logs the searched text, also when the search fails', async () => {
    const secret = 'my private unposted words 7f3a9c';
    const logged: unknown[][] = [];
    for (const level of ['log', 'info', 'warn', 'error', 'debug'] as const) {
      vi.spyOn(console, level).mockImplementation((...args: unknown[]) => {
        logged.push(args);
      });
    }

    expect((await search(secret)).status).toBe(200);
    // An error message that quotes the input must not reach the logs either.
    await fakeAi.failNext(`could not embed "${secret}"`);
    expect((await search(secret)).status).toBe(503);

    expect(logged.length).toBeGreaterThan(0);
    expect(JSON.stringify(logged, (_, v) => (v instanceof Error ? `${v.name}: ${v.message}` : v))).not.toContain('7f3a9c');

    // Nothing in the database or the index holds it.
    const tables = await env.DB.prepare(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE '%fts%' AND name NOT LIKE '_cf_%'",
    ).all<{ name: string }>();
    for (const { name } of tables.results) {
      const rows = await env.DB.prepare(`SELECT * FROM "${name}"`).all();
      expect(JSON.stringify(rows.results), name).not.toContain('7f3a9c');
    }
    for (const app of ['inventory', 'spacetime', 'money']) {
      expect(JSON.stringify(await fakeVectorize.stored(app))).not.toContain('7f3a9c');
    }
  });

  it(
    'limits searches per IP',
    async () => {
      await awaitFreshWindow();
      const ip = '203.0.113.77';
      const statuses: number[] = [];
      for (let i = 0; i < 61; i++) statuses.push((await search('short burst of similar searches', { ip })).status);
      expect(statuses.slice(0, 60).every((s) => s === 200)).toBe(true);
      expect(statuses[60]).toBe(429);
      // Another IP is not affected.
      expect((await search('short burst of similar searches', { ip: '203.0.113.78' })).status).toBe(200);
    },
    RATE_LIMIT_TEST_TIMEOUT,
  );
});
