import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it } from 'vitest';

const BASE = 'https://example.com/v1';

type Costs = { totalCents: number; items: { number: number; costCents: number | null; isMine: boolean }[] };

async function getCosts(app: string, anonId?: string): Promise<Costs> {
  const headers: Record<string, string> = { 'X-App-Id': app };
  if (anonId) headers['X-Anon-Id'] = anonId;
  const res = await exports.default.fetch(`${BASE}/costs?lang=en`, { headers });
  expect(res.status).toBe(200);
  return (await res.json()) as Costs;
}

let number = 1;
async function seed(app: string, cost: number | null, createdAt: number, author: string | null = null) {
  const n = number++;
  await env.DB.prepare(
    `INSERT INTO feedback (app_id, number, type, text, lang, author_id, cost_cents, created_at, updated_at, last_activity_at)
     VALUES (?1, ?2, 'idea', 'Scan barcodes', 'en', ?3, ?4, ?5, ?5, ?5)`,
  )
    .bind(app, n, author, cost, createdAt)
    .run();
  return n;
}

beforeAll(async () => {
  await env.DB.batch([
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('inventory', 'Inventory')"),
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('money', 'money')"),
  ]);
});

describe('GET /v1/costs', () => {
  it('is empty with a zero total when nothing has a cost', async () => {
    expect(await getCosts('money')).toEqual({ totalCents: 0, items: [], manual: [] });
  });

  it('lists only this app’s feedback with a cost, newest first, with the total', async () => {
    const me = crypto.randomUUID();
    const old = await seed('inventory', 5000, 1000);
    await seed('inventory', null, 2000);
    await seed('inventory', 0, 2500);
    const recent = await seed('inventory', 30, 3000, me);
    await seed('money', 999, 4000);

    const body = await getCosts('inventory', me);
    expect(body.items.map((i) => i.number)).toEqual([recent, old]);
    expect(body.items.map((i) => i.costCents)).toEqual([30, 5000]);
    expect(body.items[0]!.isMine).toBe(true);
    expect(body.totalCents).toBe(5030);
  });

  it('needs X-App-Id', async () => {
    const res = await exports.default.fetch(`${BASE}/costs`);
    expect(res.status).toBe(400);
  });
});
