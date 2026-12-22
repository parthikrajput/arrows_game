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
import {
  appleHttpFailure,
  appleTransaction,
  appleTransactionId,
  decodeJwsPayload,
  googleProduct,
  googleSubscription,
  googleTokenGone,
  type Result,
} from './verdict';

initializeApp();

const PRODUCTS = new Set(['coins_s', 'coins_m', 'coins_l', 'coins_xl', 'starter_pack', 'vip_monthly']);
const SUBSCRIPTIONS = new Set(['vip_monthly']);

type Body = { productId?: string; source?: string; receipt?: string; purchaseId?: string };

async function verifyGoogle(productId: string, token: string): Promise<Result> {
  const packageName = process.env.PLAY_PACKAGE_NAME;
  if (!packageName) throw new Error('PLAY_PACKAGE_NAME not set');
  const auth = new google.auth.GoogleAuth({ scopes: ['https://www.googleapis.com/auth/androidpublisher'] });
  const publisher = google.androidpublisher({ version: 'v3', auth });
  try {
    if (SUBSCRIPTIONS.has(productId)) {
      const r = await publisher.purchases.subscriptionsv2.get({ packageName, token });
      return googleSubscription(productId, r.data, Date.now());
    }
    const r = await publisher.purchases.products.get({ packageName, productId, token });
    return googleProduct(r.data.purchaseState);
  } catch (e) {
    if (googleTokenGone(e)) return { valid: false, reason: 'token no longer valid' };
    throw e;
  }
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

async function verifyApple(productId: string, transactionId: string): Promise<Result> {
  const jwt = createAppleJwt();
  const headers = { Authorization: `Bearer ${jwt}` };
  const path = `/inApps/v1/transactions/${encodeURIComponent(transactionId)}`;

  let resp = await fetch(`https://api.storekit.itunes.apple.com${path}`, { headers });
  if (resp.status === 404) {
    resp = await fetch(`https://api.storekit-sandbox.itunes.apple.com${path}`, { headers });
  }
  if (!resp.ok) return appleHttpFailure(resp.status);
  const json = (await resp.json()) as { signedTransactionInfo?: string };
  if (!json.signedTransactionInfo) throw new Error('missing signedTransactionInfo');
  const tx = decodeJwsPayload(json.signedTransactionInfo);
  return appleTransaction(productId, tx, Date.now(), SUBSCRIPTIONS.has(productId));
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
  const appleId = b.source === 'app_store' ? appleTransactionId(b.purchaseId, b.receipt) : null;
  if (b.source === 'app_store' && !appleId) {
    res.status(400).json({ valid: false, reason: 'no transaction id' });
    return;
  }
  try {
    const result: Result =
      b.source === 'google_play'
        ? await verifyGoogle(b.productId, b.receipt)
        : appleId
          ? await verifyApple(b.productId, appleId)
          : { valid: false, reason: 'unknown store' };
    // Idempotent: a retry of the same purchase gets the same answer. The app
    // remembers which purchase ids it already paid out (no accounts in Phase 1).
    res.json(result);
  } catch (e) {
    console.error('verifyPurchase failed', e);
    // The app treats only a 200 as a verdict; on anything else it keeps the
    // purchase and retries later.
    res.status(503).json({ valid: false, reason: 'try later' });
  }
});
