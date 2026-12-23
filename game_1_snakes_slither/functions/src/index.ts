// verifyPurchase: server-side receipt validation for Snakes Slither store
// purchases. The app grants nothing until this answers {valid: true}.
//
// Config (Firebase secrets / env):
//   PLAY_PACKAGE_NAME   Android application id
// The function's service account needs the "View financial data" permission
// in Play Console for the Android Publisher API.
import { initializeApp } from 'firebase-admin/app';
import { getAppCheck } from 'firebase-admin/app-check';
import { onRequest } from 'firebase-functions/v2/https';
import { google } from 'googleapis';
import {
  googleProduct,
  googleSubscription,
  googleTokenGone,
  type Result,
} from './verdict';

initializeApp();

const PRODUCTS = new Set(['coins_s', 'coins_m', 'coins_l', 'coins_xl', 'starter_pack', 'vip_monthly']);
const SUBSCRIPTIONS = new Set(['vip_monthly']);

type Body = { productId?: string; source?: string; receipt?: string };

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
    const result: Result =
      b.source === 'google_play'
        ? await verifyGoogle(b.productId, b.receipt)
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
