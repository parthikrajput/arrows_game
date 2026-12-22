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

/** Only "not found" is a verdict on the purchase; anything else is a problem on our side or Apple's. */
export function appleHttpFailure(status: number): Result {
  if (status === 404) return { valid: false, reason: 'apple http 404' };
  throw new TryLater(`apple http ${status}`);
}

export function appleTransaction(productId: string, tx: Record<string, unknown>, nowMs: number, subscription: boolean): Result {
  if (tx.productId !== productId) return { valid: false, reason: 'product mismatch' };
  if (tx.revocationDate) return { valid: false, reason: 'transaction revoked' };
  if (!subscription) return { valid: true };
  const expiresMs = Number(tx.expiresDate ?? 0);
  return {
    valid: expiresMs > nowMs,
    expiresUtc: expiresMs > 0 ? new Date(expiresMs).toISOString() : undefined,
  };
}

export function decodeJwsPayload(jws: string): Record<string, unknown> {
  const parts = jws.split('.');
  if (parts.length !== 3) throw new Error('Invalid JWS');
  return JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8')) as Record<string, unknown>;
}

/**
 * Apple's transaction number, or null when neither field holds one. It is
 * only used to look the purchase up at Apple, so it needs no trust.
 */
export function appleTransactionId(purchaseId: unknown, receipt: string): string | null {
  const isId = (v: unknown): v is string => typeof v === 'string' && /^\d{1,32}$/.test(v);
  if (isId(purchaseId)) return purchaseId;
  if (isId(receipt)) return receipt;
  try {
    const id = decodeJwsPayload(receipt).transactionId;
    return isId(id) ? id : null;
  } catch {
    return null;
  }
}
