/**
 * The one currency of every cost and tip on this backend, from the Worker
 * var `CURRENCY`: a lowercase ISO 4217 code, as Stripe writes it ("usd",
 * "eur"). Stripe tips in any other currency are left out (lib/stripe.ts).
 */

/** Used when `CURRENCY` is not set. */
export const DEFAULT_CURRENCY = 'usd';

export function currencyOf(env: { CURRENCY?: string }): string {
  return env.CURRENCY?.trim().toLowerCase() || DEFAULT_CURRENCY;
}
