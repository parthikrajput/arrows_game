import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../logging/app_logger.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

/// Store product ids. The same ids are set up in Play Console and App Store
/// Connect.
class StoreIds {
  const StoreIds._();
  static const coinsS = 'coins_s';
  static const coinsM = 'coins_m';
  static const coinsL = 'coins_l';
  static const coinsXl = 'coins_xl';
  static const starterPack = 'starter_pack';
  static const vipMonthly = 'vip_monthly';

  static const consumables = {coinsS, coinsM, coinsL, coinsXl};
  static const all = {coinsS, coinsM, coinsL, coinsXl, starterPack, vipMonthly};
}

class StoreProduct {
  const StoreProduct({required this.id, required this.price, this.rawPrice = 0, this.currency = ''});
  final String id;

  /// Localised price from the store (₹49 …).
  final String price;

  /// Price as a number and its ISO currency, for revenue analytics.
  final double rawPrice;
  final String currency;
}

enum StorePurchaseStatus { pending, purchased, restored, error, canceled }

class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.purchaseId,
    required this.status,
    required this.receipt,
    required this.source,
    this.delivered = false,
    this.native,
  });
  final String productId;

  /// Order id; granted purchases are remembered by this id so a replayed
  /// update can never pay twice.
  final String purchaseId;
  final StorePurchaseStatus status;

  /// Server verification data (purchase token / receipt).
  final String receipt;

  /// "google_play" (or "fake" in tests).
  final String source;

  /// The store already has it down as delivered, on this install or an
  /// earlier one. A paid purchase that never reached the player stays false.
  final bool delivered;
  final Object? native;
}

/// The platform store.
abstract class StoreService {
  Future<bool> isAvailable();
  Future<List<StoreProduct>> products(Set<String> ids);
  Stream<List<StorePurchase>> get purchases;
  Future<void> buy(String productId, {required bool consumable});
  Future<void> restore();

  /// Paid purchases the store still holds as undelivered: the app was closed
  /// before they were paid out, or the payment finished while it was closed.
  Future<List<StorePurchase>> unfinished();

  /// Tells the store the item was delivered. Call it only after paying out:
  /// a purchase never delivered is refunded or sent again.
  Future<void> complete(StorePurchase p);

  /// Closes a purchase that will never be delivered.
  Future<void> reject(StorePurchase p);
}

/// Real store through `in_app_purchase` (Google Play Billing / StoreKit).
class PlatformStoreService implements StoreService {
  PlatformStoreService([InAppPurchase? iap]) : _iap = iap ?? InAppPurchase.instance;
  final InAppPurchase _iap;
  final _details = <String, ProductDetails>{};

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async {
    final r = await _iap.queryProductDetails(ids);
    for (final d in r.productDetails) {
      _details[d.id] = d;
    }
    return [
      for (final d in r.productDetails)
        StoreProduct(id: d.id, price: d.price, rawPrice: d.rawPrice, currency: d.currencyCode),
    ];
  }

  @override
  Stream<List<StorePurchase>> get purchases => _iap.purchaseStream.map(
    (list) => [
      for (final p in list)
        _wrap(p),
    ],
  );

  static StorePurchase _wrap(PurchaseDetails p) {
    final id = p.purchaseID;
    // Restore on Android marks every purchase "restored", unpaid ones too.
    final unpaid = p is GooglePlayPurchaseDetails && p.billingClientPurchase.purchaseState == PurchaseStateWrapper.pending;
    return StorePurchase(
      productId: p.productID,
      purchaseId: id == null || id.isEmpty ? '${p.productID}:${p.transactionDate}' : id,
      status: unpaid
          ? StorePurchaseStatus.pending
          : switch (p.status) {
              PurchaseStatus.pending => StorePurchaseStatus.pending,
              PurchaseStatus.purchased => StorePurchaseStatus.purchased,
              PurchaseStatus.restored => StorePurchaseStatus.restored,
              PurchaseStatus.error => StorePurchaseStatus.error,
              PurchaseStatus.canceled => StorePurchaseStatus.canceled,
            },
      receipt: p.verificationData.serverVerificationData,
      source: p.verificationData.source,
      delivered: p is GooglePlayPurchaseDetails
          ? p.billingClientPurchase.isAcknowledged
          : p.status == PurchaseStatus.restored,
      native: p,
    );
  }

  static bool get _android => defaultTargetPlatform == TargetPlatform.android;

  InAppPurchaseAndroidPlatformAddition get _play =>
      _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();

  @override
  Future<void> buy(String productId, {required bool consumable}) async {
    final d = _details[productId];
    if (d == null) throw StateError('Product $productId not loaded');
    final param = PurchaseParam(productDetails: d);
    if (consumable) {
      // Google Play would otherwise use the pack up before the server has
      // checked it, and an interrupted purchase could never be found again.
      await _iap.buyConsumable(purchaseParam: param, autoConsume: !_android);
    } else {
      await _iap.buyNonConsumable(purchaseParam: param);
    }
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  /// The App Store sends unfinished purchases again on every launch by
  /// itself; Google Play has to be asked.
  @override
  Future<List<StorePurchase>> unfinished() async {
    if (!_android) return const [];
    final r = await _play.queryPastPurchases();
    final error = r.error;
    if (error != null) throw StateError('queryPastPurchases: ${error.message}');
    return [
      for (final p in r.pastPurchases)
        // A coin pack stays listed until it is used up.
        if (StoreIds.consumables.contains(p.productID) || !p.billingClientPurchase.isAcknowledged)
          if (_wrap(p) case final w when w.status == StorePurchaseStatus.purchased) w,
    ];
  }

  @override
  Future<void> reject(StorePurchase p) async {
    // Left unconfirmed, Google Play gives the money back after 3 days. The
    // App Store has no such refund and would only send it again forever.
    if (!_android) await complete(p);
  }

  @override
  Future<void> complete(StorePurchase p) async {
    final n = p.native;
    if (n is GooglePlayPurchaseDetails && StoreIds.consumables.contains(p.productId)) {
      // Using it up also confirms it, and lets the player buy the pack again.
      final r = await _play.consumePurchase(n);
      if (r.responseCode != BillingResponse.ok && r.responseCode != BillingResponse.itemNotOwned) {
        throw StateError('consume failed: ${r.responseCode}');
      }
      return;
    }
    if (n is PurchaseDetails && n.pendingCompletePurchase) await _iap.completePurchase(n);
  }
}

/// Result of server receipt validation.
class Verification {
  const Verification({required this.valid, this.expiresUtc, this.retryLater = false});
  final bool valid;

  /// VIP renewal end.
  final DateTime? expiresUtc;

  /// Network or server trouble: keep the purchase and try again later.
  final bool retryLater;
}

abstract class PurchaseVerifier {
  Future<Verification> verify(StorePurchase p);
}

/// Calls the `verifyPurchase` Cloud Function. Its URL is set at build time
/// (`--dart-define=VERIFY_PURCHASE_URL=…`).
class CloudFunctionVerifier implements PurchaseVerifier {
  CloudFunctionVerifier(this.url, {required this.appCheckToken});
  final String url;

  /// Proves to the server that the call comes from the real app. Null when
  /// no token could be had (offline, Firebase not set up).
  final Future<String?> Function() appCheckToken;

  static const _retry = Verification(valid: false, retryLater: true);

  static const configuredUrl = String.fromEnvironment('VERIFY_PURCHASE_URL');

  @override
  Future<Verification> verify(StorePurchase p) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final token = await appCheckToken();
      if (token == null) return _retry;
      final req = await client.postUrl(Uri.parse(url));
      req.headers.contentType = ContentType.json;
      req.headers.set('X-Firebase-AppCheck', token);
      req.write(jsonEncode({'productId': p.productId, 'source': p.source, 'receipt': p.receipt, 'purchaseId': p.purchaseId}));
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
      // Only a 200 is a verdict on the purchase. A refused call (401, 429 …)
      // says something about us, so the paid purchase must be kept.
      if (res.statusCode != 200) {
        AppLogger.instance.warn('iap', LogCodes.iapVerificationFailure, 'verify not answered', {'status': res.statusCode});
        return _retry;
      }
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['valid'] is! bool) return _retry;
      return Verification(
        valid: j['valid'] == true,
        expiresUtc: DateTime.tryParse(j['expiresUtc'] as String? ?? '')?.toUtc(),
      );
    } catch (e) {
      AppLogger.instance.warn('iap', LogCodes.iapVerificationFailure, 'verify failed', {'error': '$e'});
      return _retry;
    } finally {
      client.close();
    }
  }
}

/// No server configured: nothing is granted, purchases wait. Never trusts
/// a receipt on the device.
class UnconfiguredVerifier implements PurchaseVerifier {
  @override
  Future<Verification> verify(StorePurchase p) async => const Verification(valid: false, retryLater: true);
}

PurchaseVerifier defaultVerifier({required Future<String?> Function() appCheckToken}) {
  if (CloudFunctionVerifier.configuredUrl.isNotEmpty) {
    return CloudFunctionVerifier(CloudFunctionVerifier.configuredUrl, appCheckToken: appCheckToken);
  }
  // A store build without the server would take money and pay nothing out.
  if (kReleaseMode) {
    AppLogger.instance.error(
      'iap',
      LogCodes.iapVerifierMissing,
      'VERIFY_PURCHASE_URL missing in a release build: purchases cannot be delivered',
    );
  }
  return UnconfiguredVerifier();
}

/// Test and preview store: every product exists and every purchase works.
class FakeStoreService implements StoreService {
  FakeStoreService({this.available = true});
  bool available;
  final _ctrl = StreamController<List<StorePurchase>>.broadcast();
  final completed = <String>[];
  final rejected = <String>[];

  /// What [unfinished] answers.
  List<StorePurchase> held = const [];
  final owned = <String>{};
  var _n = 0;

  static const rawPrices = {
    StoreIds.coinsS: 49.0,
    StoreIds.coinsM: 149.0,
    StoreIds.coinsL: 299.0,
    StoreIds.coinsXl: 699.0,
    StoreIds.starterPack: 79.0,
    StoreIds.vipMonthly: 20.0,
  };

  static const prices = {
    StoreIds.coinsS: '₹49',
    StoreIds.coinsM: '₹149',
    StoreIds.coinsL: '₹299',
    StoreIds.coinsXl: '₹699',
    StoreIds.starterPack: '₹79',
    StoreIds.vipMonthly: '₹20',
  };

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => [
    for (final id in ids)
      if (prices.containsKey(id)) StoreProduct(id: id, price: prices[id]!, rawPrice: rawPrices[id]!, currency: 'INR'),
  ];

  @override
  Stream<List<StorePurchase>> get purchases => _ctrl.stream;

  @override
  Future<void> buy(String productId, {required bool consumable}) async {
    if (!consumable) owned.add(productId);
    _ctrl.add([
      StorePurchase(
        productId: productId,
        purchaseId: 'fake-${++_n}',
        status: StorePurchaseStatus.purchased,
        receipt: 'fake',
        source: 'fake',
      ),
    ]);
  }

  @override
  Future<void> restore() async => _ctrl.add([
    for (final id in owned)
      StorePurchase(
        productId: id,
        purchaseId: 'restored-$id',
        status: StorePurchaseStatus.restored,
        receipt: 'fake',
        source: 'fake',
        delivered: true,
      ),
  ]);

  /// Sends purchases to the app the way the real store does.
  void deliver(List<StorePurchase> list) => _ctrl.add(list);

  @override
  Future<List<StorePurchase>> unfinished() async => held;

  @override
  Future<void> complete(StorePurchase p) async => completed.add(p.purchaseId);

  @override
  Future<void> reject(StorePurchase p) async => rejected.add(p.purchaseId);
}

/// Accepts every receipt; only for the fake store.
class TrustingVerifier implements PurchaseVerifier {
  @override
  Future<Verification> verify(StorePurchase p) async => Verification(
    valid: true,
    expiresUtc: p.productId == StoreIds.vipMonthly ? DateTime.now().toUtc().add(const Duration(days: 30)) : null,
  );
}

/// Debug builds without a server use the fake store so the Shop can be
/// tried; release builds always use the real store.
bool get useFakeStore => kDebugMode && CloudFunctionVerifier.configuredUrl.isEmpty;
