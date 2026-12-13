/**
 * Tips: completed Stripe Checkout Sessions of each app's Payment Link,
 * cached in the `tips` table. The apps never talk to Stripe; they read the
 * cache through GET /v1/tips.
 *
 * Stripe is called with plain fetch, so the Worker needs no Stripe SDK.
 * API: https://docs.stripe.com/api/checkout/sessions/list
 */

import { currencyOf } from './currency';

const STRIPE_API = 'https://api.stripe.com/v1';

/** Tips older than this are read again from Stripe before GET /v1/tips answers. */
export const TIPS_STALE_MS = 15 * 60_000;

/**
 * Pull-to-refresh (`GET /v1/tips?refresh=1`) reads Stripe again only when
 * the last read is at least this old, so pulling repeatedly can't flood
 * Stripe's API.
 */
export const TIPS_MIN_REFRESH_MS = 60_000;

/**
 * A Checkout Session can complete until it expires, 24 hours after it was
 * created by default (https://docs.stripe.com/api/checkout/sessions/create#create_checkout_session-expires_at).
 * Each sync after the first reads sessions created up to this long before
 * the last sync, so late completions are not missed.
 */
const LATE_COMPLETION_MS = 24 * 60 * 60_000;

/** Stripe allows at most 100 per page. */
const PAGE_LIMIT = 100;

/** Name of a tip whose session has no line item description. */
const FALLBACK_NAME = 'Tip';

/**
 * Name of a tip of more than one item (several products, or a quantity
 * above 1): no single product name fits it.
 */
export const SEVERAL_ITEMS_NAME = '🧧 Tip';

type CheckoutSession = {
  id: string;
  created: number; // Unix seconds
  amount_total: number | null;
  currency: string | null;
  payment_status: 'paid' | 'unpaid' | 'no_payment_required';
  // Expanded, the first items only (https://docs.stripe.com/expand): enough
  // to tell one item from several.
  line_items?: { data: { description: string | null; quantity: number | null }[] };
};

type SessionPage = { data: CheckoutSession[]; has_more: boolean };

export type TipRow = { session_id: string; app_id: string; name: string; amount_cents: number; created_at: number };

/**
 * Reads new completed, paid sessions of one app's Payment Link from
 * Stripe, in the backend's currency (lib/currency.ts), and adds them to
 * `tips`. Only the product name, amount and time
 * are kept: nothing about the person tipping.
 */
export async function syncTips(env: Env, appId: string, paymentLinkId: string, now = Date.now()): Promise<number> {
  const last = await env.DB.prepare('SELECT synced_at FROM tip_sync WHERE app_id = ?')
    .bind(appId)
    .first<{ synced_at: number }>();
  const since = last ? Math.floor((last.synced_at - LATE_COMPLETION_MS) / 1000) : null;

  const currency = currencyOf(env);
  const rows: TipRow[] = [];
  let startingAfter: string | null = null;
  do {
    const page = await listSessions(env.STRIPE_SECRET_KEY, paymentLinkId, since, startingAfter);
    for (const session of page.data) {
      const row = toTipRow(appId, currency, session);
      if (row) rows.push(row);
    }
    startingAfter = page.has_more ? (page.data.at(-1)?.id ?? null) : null;
  } while (startingAfter);

  const db = env.DB;
  const insert = db.prepare(
    'INSERT OR IGNORE INTO tips (session_id, app_id, name, amount_cents, created_at) VALUES (?1, ?2, ?3, ?4, ?5)',
  );
  const results = await db.batch([
    ...rows.map((r) => insert.bind(r.session_id, r.app_id, r.name, r.amount_cents, r.created_at)),
    db
      .prepare(
        'INSERT INTO tip_sync (app_id, synced_at) VALUES (?1, ?2) ON CONFLICT (app_id) DO UPDATE SET synced_at = ?2',
      )
      .bind(appId, now),
  ]);
  return results.slice(0, rows.length).reduce((sum, r) => sum + (r.meta.changes ?? 0), 0);
}

/** Syncs every app that has a Payment Link. Used by the cron trigger. */
export async function syncAllTips(env: Env): Promise<void> {
  const { results } = await env.DB.prepare(
    'SELECT id, payment_link_id FROM apps WHERE payment_link_id IS NOT NULL',
  ).all<{ id: string; payment_link_id: string }>();
  for (const app of results) {
    try {
      await syncTips(env, app.id, app.payment_link_id);
    } catch (err) {
      // One app's failure must not stop the others.
      console.error('tips: sync failed', { appId: app.id, err: String(err) });
    }
  }
}

function toTipRow(appId: string, currency: string, session: CheckoutSession): TipRow | null {
  // "complete" can still mean the payment is processing; only paid ones count.
  if (session.payment_status !== 'paid') return null;
  // All amounts are in one currency; a payment in another can't be added up.
  if (session.currency !== currency || !session.amount_total) return null;
  const items = session.line_items?.data ?? [];
  const several = items.length > 1 || (items[0]?.quantity ?? 1) > 1;
  const name = several ? SEVERAL_ITEMS_NAME : items[0]?.description?.trim() || FALLBACK_NAME;
  return {
    session_id: session.id,
    app_id: appId,
    name,
    amount_cents: session.amount_total,
    created_at: session.created * 1000,
  };
}

async function listSessions(
  key: string,
  paymentLinkId: string,
  since: number | null,
  startingAfter: string | null,
): Promise<SessionPage> {
  const params = new URLSearchParams({
    payment_link: paymentLinkId,
    status: 'complete',
    limit: String(PAGE_LIMIT),
  });
  // The product name is the line item's description.
  params.append('expand[]', 'data.line_items');
  if (since !== null) params.set('created[gte]', String(since));
  if (startingAfter) params.set('starting_after', startingAfter);

  const res = await fetch(`${STRIPE_API}/checkout/sessions?${params}`, {
    headers: { Authorization: `Bearer ${key}` },
  });
  if (!res.ok) {
    // Stripe's error body names the problem but never the key.
    throw new Error(`Stripe ${res.status}: ${(await res.text()).slice(0, 300)}`);
  }
  return (await res.json()) as SessionPage;
}
