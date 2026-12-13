import { env, exports } from 'cloudflare:workers';
import { afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import worker from '../src/index';
import { SEVERAL_ITEMS_NAME, syncTips, TIPS_STALE_MS } from '../src/lib/stripe';

const BASE = 'https://example.com/v1';
const LINK = 'plink_test_inventory';
const HOUR = 60 * 60_000;

type Session = {
  id: string;
  created: number;
  amount_total: number | null;
  currency: string;
  payment_status: string;
  customer_details?: unknown;
  line_items: { data: { description: string | null; quantity?: number | null }[] };
};
type Tips = { checkedAt: string | null; refresh?: string; currency: string; totalCents: number; items: { name: string; amountCents: number; createdAt: string }[] };

let nextId = 1;
function session(over: Partial<Session> & { created: number }): Session {
  return {
    id: `cs_test_${nextId++}`,
    amount_total: 500,
    currency: 'usd',
    payment_status: 'paid',
    customer_details: { email: 'someone@example.com', name: 'Some One' },
    line_items: { data: [{ description: '☕️ Coffee Tip', quantity: 1 }] },
    ...over,
  };
}

/** Fakes Stripe's list endpoint: answers with `pages` in order and records each request URL. */
function fakeStripe(pages: Session[][], status = 200) {
  const urls: URL[] = [];
  let call = 0;
  const spy = vi.spyOn(globalThis, 'fetch').mockImplementation(async (input, init) => {
    const url = new URL(input instanceof Request ? input.url : String(input));
    if (url.hostname !== 'api.stripe.com') throw new Error(`unexpected fetch ${url}`);
    expect(new Headers(init?.headers).get('Authorization')).toBe('Bearer rk_test_fake');
    urls.push(url);
    if (status !== 200) return new Response('{"error":{"message":"nope"}}', { status });
    const data = pages[call] ?? [];
    const hasMore = call < pages.length - 1;
    call++;
    return Response.json({ object: 'list', data, has_more: hasMore });
  });
  return { urls, spy };
}

async function getTips(app = 'inventory', query = ''): Promise<Tips> {
  const res = await exports.default.fetch(`${BASE}/tips?lang=en${query}`, { headers: { 'X-App-Id': app } });
  expect(res.status).toBe(200);
  return (await res.json()) as Tips;
}

/** The Worker's env with `CURRENCY` set to [currency], or left out when undefined. */
function envWith(currency: string | undefined): Env {
  const copy = { ...env } as Partial<Env>;
  if (currency === undefined) delete copy.CURRENCY;
  else copy.CURRENCY = currency;
  return copy as Env;
}

/** GET /v1/tips on a Worker whose `CURRENCY` is [currency]. */
async function getTipsIn(currency: string | undefined, app = 'inventory'): Promise<Tips> {
  const ctx = { waitUntil() {}, passThroughOnException() {}, props: {} } as unknown as ExecutionContext;
  const req = new Request(`${BASE}/tips?lang=en`, { headers: { 'X-App-Id': app } });
  const res = await worker.fetch(req, envWith(currency), ctx);
  expect(res.status).toBe(200);
  return (await res.json()) as Tips;
}

async function resetApp(app: string, link: string | null, syncedAt: number | null) {
  await env.DB.batch([
    env.DB.prepare('DELETE FROM tips WHERE app_id = ?').bind(app),
    env.DB.prepare('DELETE FROM tip_sync WHERE app_id = ?').bind(app),
    env.DB.prepare('UPDATE apps SET payment_link_id = ? WHERE id = ?').bind(link, app),
  ]);
  if (syncedAt !== null) {
    await env.DB.prepare('INSERT INTO tip_sync (app_id, synced_at) VALUES (?, ?)').bind(app, syncedAt).run();
  }
}

beforeAll(async () => {
  await env.DB.batch([
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('inventory', 'Inventory')"),
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('spacetime', 'SpaceTime')"),
    env.DB.prepare("INSERT INTO apps (id, name) VALUES ('money', 'money')"),
  ]);
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('syncTips', () => {
  it('keeps only paid sessions in the currency (usd here), with the product name, amount and time', async () => {
    await resetApp('inventory', LINK, null);
    const t = 1_790_000_000;
    fakeStripe([
      [
        session({ id: 'cs_paid', created: t, amount_total: 289 }),
        session({ id: 'cs_unpaid', created: t, payment_status: 'unpaid' }),
        session({ id: 'cs_eur', created: t, currency: 'eur' }),
        session({ id: 'cs_zero', created: t, amount_total: 0 }),
        session({ id: 'cs_noname', created: t + 1, line_items: { data: [] } }),
      ],
    ]);
    expect(await syncTips(env, 'inventory', LINK, t * 1000)).toBe(2);
    const { results } = await env.DB.prepare('SELECT * FROM tips WHERE app_id = ? ORDER BY session_id').bind('inventory').all();
    expect(results).toEqual([
      { session_id: 'cs_noname', app_id: 'inventory', name: 'Tip', amount_cents: 500, created_at: (t + 1) * 1000 },
      { session_id: 'cs_paid', app_id: 'inventory', name: '☕️ Coffee Tip', amount_cents: 289, created_at: t * 1000 },
    ]);
  });

  // Johannes, round 3: a tip of more than one item gets one name for all.
  it(`names a tip of more than one item "${SEVERAL_ITEMS_NAME}"; one item keeps its product name`, async () => {
    await resetApp('inventory', LINK, null);
    const t = 1_790_000_000;
    fakeStripe([
      [
        session({
          id: 'cs_a_two_products',
          created: t,
          line_items: { data: [{ description: '☕️ Coffee Tip', quantity: 1 }, { description: '🍰 Cake Tip', quantity: 1 }] },
        }),
        session({ id: 'cs_b_three_coffees', created: t, line_items: { data: [{ description: '☕️ Coffee Tip', quantity: 3 }] } }),
        session({ id: 'cs_c_one_cake', created: t, line_items: { data: [{ description: '🍰 Cake Tip', quantity: 1 }] } }),
        session({ id: 'cs_d_no_quantity', created: t, line_items: { data: [{ description: '🍕 Pizza Tip', quantity: null }] } }),
      ],
    ]);
    expect(await syncTips(env, 'inventory', LINK, t * 1000)).toBe(4);
    const { results } = await env.DB.prepare('SELECT session_id, name FROM tips WHERE app_id = ? ORDER BY session_id')
      .bind('inventory')
      .all();
    expect(results).toEqual([
      { session_id: 'cs_a_two_products', name: '🧧 Tip' },
      { session_id: 'cs_b_three_coffees', name: '🧧 Tip' },
      { session_id: 'cs_c_one_cake', name: '🍰 Cake Tip' },
      { session_id: 'cs_d_no_quantity', name: '🍕 Pizza Tip' },
    ]);
  });

  it('with CURRENCY eur, keeps only the EUR sessions', async () => {
    await resetApp('inventory', LINK, null);
    const t = 1_790_000_000;
    fakeStripe([
      [
        session({ id: 'cs_eur', created: t, amount_total: 250, currency: 'eur' }),
        session({ id: 'cs_usd', created: t, amount_total: 500, currency: 'usd' }),
      ],
    ]);
    expect(await syncTips(envWith('eur'), 'inventory', LINK, t * 1000)).toBe(1);
    const { results } = await env.DB.prepare('SELECT session_id, amount_cents FROM tips WHERE app_id = ?').bind('inventory').all();
    expect(results).toEqual([{ session_id: 'cs_eur', amount_cents: 250 }]);
  });

  it('without CURRENCY, keeps only the USD sessions', async () => {
    await resetApp('inventory', LINK, null);
    const t = 1_790_000_000;
    fakeStripe([[session({ id: 'cs_eur', created: t, currency: 'eur' }), session({ id: 'cs_usd', created: t })]]);
    expect(await syncTips(envWith(undefined), 'inventory', LINK, t * 1000)).toBe(1);
    const { results } = await env.DB.prepare('SELECT session_id FROM tips WHERE app_id = ?').bind('inventory').all();
    expect(results).toEqual([{ session_id: 'cs_usd' }]);
  });

  it('asks for complete sessions of the Payment Link with line items, all pages', async () => {
    await resetApp('inventory', LINK, null);
    const { urls } = fakeStripe([[session({ id: 'cs_a', created: 100 })], [session({ id: 'cs_b', created: 50 })]]);
    expect(await syncTips(env, 'inventory', LINK)).toBe(2);
    expect(urls).toHaveLength(2);
    const first = urls[0]!.searchParams;
    expect(urls[0]!.pathname).toBe('/v1/checkout/sessions');
    expect(first.get('payment_link')).toBe(LINK);
    expect(first.get('status')).toBe('complete');
    expect(first.get('limit')).toBe('100');
    expect(first.getAll('expand[]')).toEqual(['data.line_items']);
    expect(first.has('created[gte]')).toBe(false);
    expect(first.has('starting_after')).toBe(false);
    expect(urls[1]!.searchParams.get('starting_after')).toBe('cs_a');
  });

  it('after the first sync, reads only sessions from 24 hours before the last one', async () => {
    const last = Date.UTC(2026, 10, 10);
    await resetApp('inventory', LINK, last);
    const { urls } = fakeStripe([[]]);
    await syncTips(env, 'inventory', LINK, last + HOUR);
    expect(urls[0]!.searchParams.get('created[gte]')).toBe(String((last - 24 * HOUR) / 1000));
    const row = await env.DB.prepare('SELECT synced_at FROM tip_sync WHERE app_id = ?').bind('inventory').first();
    expect(row).toEqual({ synced_at: last + HOUR });
  });

  it('adds a session only once', async () => {
    await resetApp('inventory', LINK, null);
    const same = session({ id: 'cs_once', created: 100 });
    fakeStripe([[same], [same]]);
    expect(await syncTips(env, 'inventory', LINK)).toBe(1);
  });

  it('throws on a Stripe error and leaves the sync time alone', async () => {
    await resetApp('inventory', LINK, null);
    fakeStripe([], 401);
    await expect(syncTips(env, 'inventory', LINK)).rejects.toThrow('Stripe 401');
    expect(await env.DB.prepare('SELECT 1 FROM tip_sync WHERE app_id = ?').bind('inventory').first()).toBeNull();
  });
});

describe('GET /v1/tips', () => {
  it('reads Stripe when never synced, then lists newest first with the total and no personal data', async () => {
    await resetApp('inventory', LINK, null);
    fakeStripe([
      [
        session({ id: 'cs_new', created: 2_000_000_000, amount_total: 289 }),
        session({ id: 'cs_old', created: 1_000_000_000, amount_total: 1000, line_items: { data: [{ description: 'Cake Tip' }] } }),
      ],
    ]);
    const before = Date.now();
    const body = await getTips();
    expect(Date.parse(body.checkedAt!)).toBeGreaterThanOrEqual(before);
    expect(body).toEqual({
      checkedAt: body.checkedAt,
      currency: 'usd',
      totalCents: 1289,
      items: [
        { name: '☕️ Coffee Tip', amountCents: 289, createdAt: new Date(2_000_000_000_000).toISOString() },
        { name: 'Cake Tip', amountCents: 1000, createdAt: new Date(1_000_000_000_000).toISOString() },
      ],
    });
    expect(JSON.stringify(body)).not.toContain('example.com');
    expect(JSON.stringify(body)).not.toContain('cs_');
  });

  it('says the currency: CURRENCY in lowercase, usd when not set', async () => {
    await resetApp('money', null, null);
    expect((await getTipsIn('eur', 'money')).currency).toBe('eur');
    expect((await getTipsIn('EUR', 'money')).currency).toBe('eur');
    expect((await getTipsIn(undefined, 'money')).currency).toBe('usd');
    expect((await getTipsIn('', 'money')).currency).toBe('usd');
  });

  it('with CURRENCY eur, lists the EUR tips and leaves out the USD ones', async () => {
    await resetApp('inventory', LINK, null);
    fakeStripe([
      [
        session({ id: 'cs_eur_tip', created: 2_000_000_000, amount_total: 300, currency: 'eur' }),
        session({ id: 'cs_usd_tip', created: 2_000_000_000, amount_total: 500, currency: 'usd' }),
      ],
    ]);
    const body = await getTipsIn('eur');
    expect(body.currency).toBe('eur');
    expect(body.totalCents).toBe(300);
    expect(body.items).toHaveLength(1);
  });

  it('serves the cache without calling Stripe while it is fresh', async () => {
    await resetApp('inventory', LINK, Date.now());
    await env.DB.prepare("INSERT INTO tips VALUES ('cs_c', 'inventory', 'Tip', 700, 5)").run();
    const { spy } = fakeStripe([[]]);
    expect((await getTips()).totalCents).toBe(700);
    expect(spy).not.toHaveBeenCalled();
  });

  it('syncs again once the cache is older than 15 minutes', async () => {
    await resetApp('inventory', LINK, Date.now() - TIPS_STALE_MS - 1000);
    const { spy } = fakeStripe([[session({ created: 1_900_000_000, amount_total: 100 })]]);
    expect((await getTips()).totalCents).toBe(100);
    expect(spy).toHaveBeenCalledTimes(1);
  });

  it('refresh=1 reads Stripe when the last read is a minute old or more', async () => {
    await resetApp('inventory', LINK, Date.now() - 61_000);
    const { spy } = fakeStripe([[session({ created: 1_900_000_000, amount_total: 250 })]]);
    const body = await getTips('inventory', '&refresh=1');
    expect(spy).toHaveBeenCalledTimes(1);
    expect(body.refresh).toBe('done');
    expect(body.totalCents).toBe(250);
    expect(Date.now() - Date.parse(body.checkedAt!)).toBeLessThan(5000);
  });

  it('refresh=1 within a minute of the last read serves the cache and says when it was read', async () => {
    const last = Date.now() - 20_000;
    await resetApp('inventory', LINK, last);
    const { spy } = fakeStripe([[]]);
    const body = await getTips('inventory', '&refresh=1');
    expect(spy).not.toHaveBeenCalled();
    expect(body.refresh).toBe('too_soon');
    expect(body.checkedAt).toBe(new Date(last).toISOString());
  });

  it('refresh=1 says when Stripe failed', async () => {
    await resetApp('inventory', LINK, Date.now() - 120_000);
    fakeStripe([], 500);
    expect((await getTips('inventory', '&refresh=1')).refresh).toBe('failed');
  });

  it('without refresh=1 a two-minute-old cache is still fresh', async () => {
    await resetApp('inventory', LINK, Date.now() - 120_000);
    const { spy } = fakeStripe([[]]);
    await getTips();
    expect(spy).not.toHaveBeenCalled();
  });

  it('serves the cache when Stripe fails', async () => {
    await resetApp('inventory', LINK, null);
    await env.DB.prepare("INSERT INTO tips VALUES ('cs_d', 'inventory', 'Tip', 300, 5)").run();
    fakeStripe([], 500);
    const body = await getTips();
    expect(body.totalCents).toBe(300);
    // Never read successfully.
    expect(body.checkedAt).toBeNull();
  });

  it('never calls Stripe for an app without a Payment Link', async () => {
    await resetApp('money', null, null);
    const { spy } = fakeStripe([[]]);
    expect(await getTips('money')).toEqual({ checkedAt: null, currency: 'usd', totalCents: 0, items: [] });
    expect(spy).not.toHaveBeenCalled();
  });

  it('shows each app only its own tips', async () => {
    await resetApp('inventory', LINK, Date.now());
    await resetApp('spacetime', 'plink_st', Date.now());
    await env.DB.prepare("INSERT INTO tips VALUES ('cs_st', 'spacetime', 'Tip', 900, 5)").run();
    fakeStripe([[]]);
    expect((await getTips('inventory')).items).toEqual([]);
    expect((await getTips('spacetime')).totalCents).toBe(900);
  });
});

describe('cron trigger', () => {
  it('syncs every app with a Payment Link and keeps going after one fails', async () => {
    await resetApp('inventory', 'plink_broken', null);
    await resetApp('spacetime', 'plink_st', null);
    await resetApp('money', null, null);
    const links: string[] = [];
    vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
      const url = new URL(String(input));
      const link = url.searchParams.get('payment_link')!;
      links.push(link);
      if (link === 'plink_broken') return new Response('{}', { status: 500 });
      return Response.json({ data: [session({ id: 'cs_cron', created: 100 })], has_more: false });
    });
    const waits: Promise<unknown>[] = [];
    const ctx = { waitUntil: (p: Promise<unknown>) => waits.push(p), passThroughOnException() {}, props: {} };
    await worker.scheduled!({ cron: '*/15 * * * *', scheduledTime: Date.now(), noRetry() {} } as ScheduledController, env, ctx as unknown as ExecutionContext);
    await Promise.all(waits);
    expect(links.sort()).toEqual(['plink_broken', 'plink_st']);
    expect(await env.DB.prepare("SELECT app_id FROM tips WHERE session_id = 'cs_cron'").first()).toEqual({ app_id: 'spacetime' });
  });
});
