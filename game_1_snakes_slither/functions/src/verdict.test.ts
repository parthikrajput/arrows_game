import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  TryLater,
  appleHttpFailure,
  appleTransaction,
  appleTransactionId,
  googleProduct,
  googleSubscription,
  googleTokenGone,
} from './verdict';

const now = Date.parse('2026-12-22T00:00:00Z');
const later = '2027-01-10T00:00:00Z';
const before = '2026-12-01T00:00:00Z';
const vip = (subscriptionState: string, expiryTime: string, productId = 'vip_monthly') => ({
  subscriptionState,
  lineItems: [{ productId, expiryTime }],
});

test('active VIP is valid until its expiry', () => {
  assert.deepEqual(googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_ACTIVE', later), now), {
    valid: true,
    expiresUtc: later,
    reason: undefined,
  });
});

test('cancelled VIP keeps the time already paid for, then ends', () => {
  assert.equal(googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_CANCELED', later), now).valid, true);
  assert.equal(googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_CANCELED', before), now).valid, false);
});

test('VIP on hold, expired or for another product is refused', () => {
  assert.equal(googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_ON_HOLD', later), now).valid, false);
  assert.equal(googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_EXPIRED', before), now).valid, false);
  assert.equal(googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_ACTIVE', later, 'other'), now).valid, false);
});

test('an unfinished Google payment is asked about again, never refused', () => {
  assert.throws(() => googleProduct(2), TryLater);
  assert.throws(() => googleProduct(undefined), TryLater);
  assert.throws(() => googleSubscription('vip_monthly', vip('SUBSCRIPTION_STATE_PENDING', later), now), TryLater);
  assert.equal(googleProduct(0).valid, true);
  assert.equal(googleProduct(1).valid, false);
});

test('only a dead Google token is final; a permission error is not', () => {
  assert.equal(googleTokenGone({ code: 410 }), true);
  assert.equal(googleTokenGone({ response: { status: 410 } }), true);
  assert.equal(googleTokenGone({ code: 401 }), false);
  assert.equal(googleTokenGone(new Error('network')), false);
});

test('wrong Apple credentials or an Apple outage never refuse a purchase', () => {
  for (const s of [401, 429, 500]) assert.throws(() => appleHttpFailure(s), TryLater);
  assert.equal(appleHttpFailure(404).valid, false);
});

test('Apple purchases: product, refund and expiry are checked', () => {
  assert.equal(appleTransaction('coins_s', { productId: 'coins_s' }, now, false).valid, true);
  assert.equal(appleTransaction('coins_xl', { productId: 'coins_s' }, now, false).valid, false);
  assert.equal(appleTransaction('coins_s', { productId: 'coins_s', revocationDate: 1 }, now, false).valid, false);
  assert.equal(appleTransaction('vip_monthly', { productId: 'vip_monthly', expiresDate: now + 1 }, now, true).valid, true);
  assert.equal(appleTransaction('vip_monthly', { productId: 'vip_monthly', expiresDate: now - 1 }, now, true).valid, false);
});

test('the Apple transaction number is found, never made up', () => {
  const jws = `h.${Buffer.from(JSON.stringify({ transactionId: '2000000123' })).toString('base64url')}.s`;
  assert.equal(appleTransactionId('42', jws), '42');
  assert.equal(appleTransactionId('coins_s:1766361600000', jws), '2000000123');
  assert.equal(appleTransactionId(undefined, 'junk'), null);
  assert.equal(appleTransactionId('../42', 'junk'), null);
});
