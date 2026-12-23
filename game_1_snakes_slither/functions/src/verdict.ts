// What a store's answer means for a purchase. Kept free of network calls so
// every case can be tested.

export type Result = { valid: boolean; expiresUtc?: string; reason?: string };

/**
 * The store has not given a final answer (payment still open, our own
 * credentials refused, store down). The app keeps the purchase and asks again.
 */
export class TryLater extends Error {}

export type GoogleSubscription = {
  subscriptionState?: string | null;
  lineItems?: { productId?: string | null; expiryTime?: string | null }[] | null;
};

export function googleSubscription(productId: string, sub: GoogleSubscription, nowMs: number): Result {
  const state = sub.subscriptionState ?? 'unknown';
  if (state === 'SUBSCRIPTION_STATE_PENDING') throw new TryLater(state);
  const item = sub.lineItems?.find((i) => i.productId === productId);
  if (!item) return { valid: false, reason: 'product mismatch' };
  const expiresUtc = item.expiryTime ?? undefined;
  const paidUp = expiresUtc !== undefined && Date.parse(expiresUtc) > nowMs;
  // Cancelled only means it won't renew: the paid time still belongs to the player.
  const active =
    state === 'SUBSCRIPTION_STATE_ACTIVE' ||
    state === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD' ||
    (state === 'SUBSCRIPTION_STATE_CANCELED' && paidUp);
  return { valid: active, expiresUtc, reason: active ? undefined : state };
}

export function googleProduct(purchaseState: number | null | undefined): Result {
  // 0 = purchased, 1 = canceled, 2 = pending.
  if (purchaseState === 0) return { valid: true };
  if (purchaseState === 1) return { valid: false, reason: 'canceled' };
  throw new TryLater(`purchaseState ${purchaseState}`);
}

/** Google answers 410 once a purchase token is no longer valid; other errors are ours or temporary. */
export function googleTokenGone(e: unknown): boolean {
  const err = e as { code?: unknown; status?: unknown; response?: { status?: unknown } } | null;
  return [err?.code, err?.status, err?.response?.status].some((c) => Number(c) === 410);
}
