// verifyPurchase: server-side receipt validation for Snakes Slither store
// purchases. The app grants nothing until this answers {valid: true}.
//
// Config (Firebase secrets / env):
//   PLAY_PACKAGE_NAME   Android application id
//   APPLE_KEY_ID        App Store Connect In-App Purchase API Key ID
//   APPLE_ISSUER_ID     App Store Connect Issuer ID
//   APPLE_BUNDLE_ID     iOS bundle identifier
//   APPLE_PRIVATE_KEY   App Store Connect ES256 private key (.p8 PEM)
// The function's service account needs the "View financial data" permission
// in Play Console for the Android Publisher API.
import { createSign } from 'node:crypto';
import { initializeApp } from 'firebase-admin/app';
import { getAppCheck } from 'firebase-admin/app-check';
import { onRequest } from 'firebase-functions/v2/https';
import { google } from 'googleapis';

initializeApp();

const PRODUCTS = new Set(['coins_s', 'coins_m', 'coins_l', 'coins_xl', 'starter_pack', 'vip_monthly']);
const SUBSCRIPTIONS = new Set(['vip_monthly']);

type Body = { productId?: string; source?: string; receipt?: string; purchaseId?: string };
type Result = { valid: boolean; expiresUtc?: string; reason?: string };

async function verifyGoogle(productId: string, token: string): Promise<Result> {
  const packageName = process.env.PLAY_PACKAGE_NAME;
  if (!packageName) throw new Error('PLAY_PACKAGE_NAME not set');
  const auth = new google.auth.GoogleAuth({ scopes: ['https://www.googleapis.com/auth/androidpublisher'] });
  const publisher = google.androidpublisher({ version: 'v3', auth });
  if (SUBSCRIPTIONS.has(productId)) {
    const r = await publisher.purchases.subscriptionsv2.get({ packageName, token });
    const state = r.data.subscriptionState;
    const expiry = r.data.lineItems?.[0]?.expiryTime ?? undefined;
    const active = state === 'SUBSCRIPTION_STATE_ACTIVE' || state === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD';
    return { valid: active, expiresUtc: expiry, reason: active ? undefined : state ?? 'unknown' };
  }
  const r = await publisher.purchases.products.get({ packageName, productId, token });
  // 0 = purchased, 1 = canceled, 2 = pending.
  const ok = r.data.purchaseState === 0;
  return { valid: ok, reason: ok ? undefined : `purchaseState ${r.data.purchaseState}` };
}

function base64Url(input: Buffer | string): string {
  return Buffer.from(input).toString('base64url');
}

function createAppleJwt(): string {
  const keyId = process.env.APPLE_KEY_ID;
  const issuerId = process.env.APPLE_ISSUER_ID;
  const bundleId = process.env.APPLE_BUNDLE_ID;
  const privateKey = process.env.APPLE_PRIVATE_KEY?.replace(/\\n/g, '\n');
  if (!keyId || !issuerId || !bundleId || !privateKey) {
    throw new Error('Apple App Store Server API credentials not set');
  }
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'ES256', kid: keyId, typ: 'JWT' }));
  const payload = base64Url(
    JSON.stringify({
      iss: issuerId,
      iat: now,
      exp: now + 300,
      aud: 'appstoreconnect-v1',
      bid: bundleId,
    }),
  );
  const data = `${header}.${payload}`;
  const sig = createSign('SHA256').update(data).sign({ key: privateKey, dsaEncoding: 'ieee-p1363' });
  return `${data}.${base64Url(sig)}`;
}

function decodeJwsPayload(jws: string): Record<string, unknown> {
  const parts = jws.split('.');
  if (parts.length !== 3) throw new Error('Invalid JWS');
  return JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8')) as Record<string, unknown>;
}

async function verifyApple(productId: string, transactionId: string): Promise<Result> {
  const jwt = createAppleJwt();
  const headers = { Authorization: `Bearer ${jwt}` };
  const path = `/inApps/v1/transactions/${encodeURIComponent(transactionId)}`;

  let resp = await fetch(`https://api.storekit.itunes.apple.com${path}`, { headers });
  if (resp.status === 404) {
    resp = await fetch(`https://api.storekit-sandbox.itunes.apple.com${path}`, { headers });
  }
  if (!resp.ok) {
    return { valid: false, reason: `apple http ${resp.status}` };
  }
  const json = (await resp.json()) as { signedTransactionInfo?: string };
  if (!json.signedTransactionInfo) {
    return { valid: false, reason: 'missing signedTransactionInfo' };
  }
  const tx = decodeJwsPayload(json.signedTransactionInfo);
  if (tx.productId !== productId) {
    return { valid: false, reason: 'product mismatch' };
  }
  if (tx.revocationDate) {
    return { valid: false, reason: 'transaction revoked' };
  }
  if (SUBSCRIPTIONS.has(productId)) {
    const expiresMs = Number(tx.expiresDate ?? 0);
    return {
      valid: expiresMs > Date.now(),
      expiresUtc: expiresMs > 0 ? new Date(expiresMs).toISOString() : undefined,
    };
  }
  return { valid: true };
}

export const verifyPurchase = onRequest({ cors: false, region: 'asia-south1' }, async (req, res) => {
  if (req.method !== 'POST') {
    res.status(405).json({ valid: false, reason: 'POST only' });
    return;
  }

  const appCheckToken = req.header('X-Firebase-AppCheck');
  if (!appCheckToken) {
    res.status(401).json({ valid: false, reason: 'missing app check token' });
    return;
  }
  try {
    await getAppCheck().verifyToken(appCheckToken);
  } catch {
    res.status(401).json({ valid: false, reason: 'invalid app check token' });
    return;
  }

  const b = (req.body ?? {}) as Body;
  if (!b.productId || !PRODUCTS.has(b.productId) || !b.receipt || typeof b.receipt !== 'string' || b.receipt.length > 100000) {
    res.status(400).json({ valid: false, reason: 'bad request' });
    return;
  }
  try {
    const result =
      b.source === 'google_play'
        ? await verifyGoogle(b.productId, b.receipt)
        : b.source === 'app_store'
          ? await verifyApple(b.productId, b.purchaseId ?? b.receipt)
          : { valid: false, reason: 'unknown store' };
    // Idempotent: a retry of the same purchase gets the same answer. The app
    // remembers which purchase ids it already paid out (no accounts in Phase 1).
    res.json(result);
  } catch (e) {
    console.error('verifyPurchase failed', e);
    // 5xx tells the app to keep the purchase and retry later.
    res.status(503).json({ valid: false, reason: 'try later' });
  }
});
