import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/services/store_service.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/iap_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';

import 'game_bloc_test.dart' show InstantAds;
import 'iap_test.dart' show FakeClock, ScriptedVerifier;

const _retry = Verification(valid: false, retryLater: true);

/// Answers only when the test says so.
class _SlowVerifier implements PurchaseVerifier {
  final answer = Completer<Verification>();
  @override
  Future<Verification> verify(StorePurchase p) => answer.future;
}

class _FailingCloseStore extends FakeStoreService {
  @override
  Future<void> complete(StorePurchase p) async => throw StateError('billing disconnected');
}

StorePurchase _pack(String id, {StorePurchaseStatus status = StorePurchaseStatus.purchased}) =>
    StorePurchase(productId: StoreIds.coinsS, purchaseId: id, status: status, receipt: 'token', source: 'google_play');

StorePurchase _vip(StorePurchaseStatus status) =>
    StorePurchase(productId: StoreIds.vipMonthly, purchaseId: 'v1', status: status, receipt: 't', source: 'google_play');

// ---- a stand-in for the billing plugin, under the real PlatformStoreService

class _PluginFake implements InAppPurchase {
  final play = _PlayFake();
  final stream = StreamController<List<PurchaseDetails>>.broadcast();
  bool? autoConsume;
  final confirmed = <String?>[];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => stream.stream;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async => ProductDetailsResponse(
    productDetails: [
      for (final id in ids)
        ProductDetails(id: id, title: id, description: id, price: '₹49', rawPrice: 49, currencyCode: 'INR'),
    ],
    notFoundIDs: const [],
  );
  @override
  Future<bool> buyConsumable({required PurchaseParam purchaseParam, bool autoConsume = true}) async {
    this.autoConsume = autoConsume;
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => confirmed.add(purchase.purchaseID);

  /// The add-on's base type isn't exported by the plugin, so its getter is
  /// answered here.
  @override
  dynamic noSuchMethod(Invocation i) =>
      i.memberName == #getPlatformAddition ? play : super.noSuchMethod(i);
}

class _PlayFake implements InAppPurchaseAndroidPlatformAddition {
  List<GooglePlayPurchaseDetails> past = [];
  final consumed = <String?>[];
  BillingResponse consumeAnswer = BillingResponse.ok;

  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases({String? applicationUserName}) async =>
      QueryPurchaseDetailsResponse(pastPurchases: past);
  @override
  Future<BillingResultWrapper> consumePurchase(PurchaseDetails purchase) async {
    consumed.add(purchase.purchaseID);
    return BillingResultWrapper(responseCode: consumeAnswer);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

GooglePlayPurchaseDetails _play(
  String product,
  String order, {
  bool acknowledged = false,
  PurchaseStateWrapper state = PurchaseStateWrapper.purchased,
}) => GooglePlayPurchaseDetails.fromPurchase(
  PurchaseWrapper(
    orderId: order,
    packageName: 'p',
    purchaseTime: 7,
    purchaseToken: 'token-$order',
    signature: '',
    products: [product],
    isAutoRenewing: false,
    originalJson: '',
    isAcknowledged: acknowledged,
    purchaseState: state,
  ),
).single;

void main() {
  late SaveStore save;
  late FakeClock clock;
  late TimeGuard time;
  late WalletCubit wallet;
  late ProgressCubit progress;
  late AdsCubit ads;
  late FakeStoreService store;
  late ScriptedVerifier verifier;
  late int start;

  setUp(() async {
    save = await SaveStore.at(Directory.systemTemp.createTempSync('iap_safety').path);
    clock = FakeClock();
    time = TimeGuard(save, clock);
    wallet = WalletCubit(save);
    progress = ProgressCubit(save);
    ads = AdsCubit(save, InstantAds(), time);
    store = FakeStoreService();
    verifier = ScriptedVerifier();
    start = wallet.state.coins;
  });

  Future<IapCubit> open({StoreService? shop, PurchaseVerifier? check}) async {
    final c = IapCubit(save, shop ?? store, check ?? verifier, time, wallet, progress, ads);
    addTearDown(c.close);
    await c.init();
    return c;
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

  group('purchase flow', () {
    test('closed while the server is checking: saved, and paid on the next launch', () async {
      final slow = _SlowVerifier();
      final first = await open(check: slow);
      await first.buy(StoreIds.coinsS);
      await settle();
      expect(save.read('iap')!['pending'], hasLength(1), reason: 'on disk before the server answers');
      expect(store.completed, isEmpty);
      await first.close();
      slow.answer.complete(const Verification(valid: true));
      await settle();
      expect(wallet.state.coins, start);

      final next = await open();
      expect(wallet.state.coins, start + 350);
      expect(next.state.pending, isEmpty);
    });

    test('the same purchase sent twice while it is checked pays once', () async {
      final slow = _SlowVerifier();
      await open(check: slow);
      store.deliver([_pack('g1')]);
      store.deliver([_pack('g1')]);
      await settle();
      slow.answer.complete(const Verification(valid: true));
      await settle();
      expect(wallet.state.coins, start + 350);
    });

    test('a payment finished while the app was closed is delivered at launch', () async {
      store.held = [_pack('upi-1')];
      await open();
      expect(wallet.state.coins, start + 350);
      expect(store.completed, ['upi-1']);
    });

    test('coming back to the front delivers what is waiting', () async {
      final c = await open();
      store.held = [_pack('upi-1')];
      await c.refresh();
      expect(wallet.state.coins, start + 350);
    });

    test('not told "delivered" until the coins are paid', () async {
      verifier.answer = _retry;
      final c = await open();
      store.deliver([_pack('g1')]);
      await settle();
      expect(store.completed, isEmpty);
      verifier.answer = const Verification(valid: true);
      await c.refresh();
      expect(wallet.state.coins, start + 350);
      expect(store.completed, ['g1']);
    });

    test('a failed close keeps the coins and never pays again', () async {
      final shop = _FailingCloseStore();
      final c = await open(shop: shop);
      shop.deliver([_pack('g1')]);
      await settle();
      expect(wallet.state.coins, start + 350);
      shop.held = [_pack('g1')];
      await c.refresh();
      expect(wallet.state.coins, start + 350);
    });

    test('a store error is never marked delivered', () async {
      await open();
      store.deliver([_pack('g1', status: StorePurchaseStatus.error)]);
      await settle();
      expect(store.completed, isEmpty);
      expect(store.rejected, ['g1']);
    });

    test('a refused receipt is not marked delivered and is asked about once', () async {
      verifier.answer = const Verification(valid: false);
      final c = await open();
      store.held = [_pack('g1')];
      await c.refresh();
      await c.refresh();
      expect(verifier.calls, 1);
      expect(store.completed, isEmpty);
      expect(c.state.pending, isEmpty);
      expect(c.state.message, IapMessage.unverified);
    });

    test('a store that is offline at launch works once it is back', () async {
      store.available = false;
      final c = await open();
      expect(c.state.available, isFalse);
      store.available = true;
      await c.refresh();
      expect(c.state.available, isTrue);
    });
  });

  group('VIP', () {
    test('72 h offline grace, then ads return', () {
      ads.setVipUntil(clock.t.toUtc());
      clock.t = clock.t.add(const Duration(hours: 71));
      expect(ads.vipActive, isTrue);
      expect(ads.vipPaid, isFalse);
      clock.t = clock.t.add(const Duration(hours: 2));
      expect(ads.vipActive, isFalse);
    });

    test('grace stays while the server can not be asked, ends when nothing was renewed', () async {
      ads.setVipUntil(clock.t.toUtc().subtract(const Duration(hours: 1)));
      verifier.answer = _retry;
      store.owned.add(StoreIds.vipMonthly);
      final c = await open(); // asks the store in the background
      await Future<void>.delayed(IapCubit.restoreWait + const Duration(milliseconds: 200));
      await c.idle;
      expect(ads.vipActive, isTrue);

      store.owned.clear();
      await c.restore(silent: true);
      await Future<void>.delayed(IapCubit.restoreWait + const Duration(milliseconds: 200));
      await c.idle;
      expect(ads.vipActive, isFalse);
    });

    test('a renewal found in the grace extends the pass', () async {
      final renewed = clock.t.toUtc().add(const Duration(days: 29));
      final c = await open();
      ads.setVipUntil(clock.t.toUtc().subtract(const Duration(hours: 1)));
      verifier.answer = Verification(valid: true, expiresUtc: renewed);
      store.deliver([_vip(StorePurchaseStatus.restored)]);
      await settle();
      expect(ads.vipPaid, isTrue);
      expect(c.state.pending, isEmpty);
    });
  });

  group('server call', () {
    late HttpServer server;
    late int status;
    late String body;
    String? seenToken;

    setUp(() async {
      status = 200;
      body = '{"valid":true}';
      seenToken = null;
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((r) async {
        await r.drain<void>();
        seenToken = r.headers.value('X-Firebase-AppCheck');
        r.response
          ..statusCode = status
          ..write(body);
        await r.response.close();
      });
    });
    tearDown(() => server.close(force: true));

    Future<Verification> ask({String? token = 'app-token'}) =>
        CloudFunctionVerifier('http://127.0.0.1:${server.port}', appCheckToken: () async => token).verify(_pack('g1'));

    test('sends the App Check token', () async {
      expect((await ask()).valid, isTrue);
      expect(seenToken, 'app-token');
    });

    test('without a token it waits instead of calling', () async {
      expect((await ask(token: null)).retryLater, isTrue);
      expect(seenToken, isNull);
    });

    for (final s in [400, 401, 403, 429, 500, 503]) {
      test('HTTP $s keeps the purchase', () async {
        status = s;
        body = jsonEncode({'valid': false});
        final v = await ask();
        expect(v.valid, isFalse);
        expect(v.retryLater, isTrue);
      });
    }

    test('only a real "valid: false" refuses', () async {
      body = '{"valid":false}';
      expect((await ask()).retryLater, isFalse);
      body = '{}';
      expect((await ask()).retryLater, isTrue);
      body = '<html>';
      expect((await ask()).retryLater, isTrue);
    });
  });

  group('Google Play', () {
    late _PluginFake plugin;
    late PlatformStoreService shop;
    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      plugin = _PluginFake();
      shop = PlatformStoreService(plugin);
    });

    test('a coin pack is not used up at purchase, only after delivery', () async {
      await shop.products({StoreIds.coinsS});
      await shop.buy(StoreIds.coinsS, consumable: true);
      expect(plugin.autoConsume, isFalse);

      plugin.play.past = [_play(StoreIds.coinsS, 'g1')];
      final p = (await shop.unfinished()).single;
      expect(plugin.play.consumed, isEmpty);
      await shop.complete(p);
      expect(plugin.play.consumed, ['g1']);
    });

    test('the App Store still consumes by itself', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await shop.products({StoreIds.coinsS});
      await shop.buy(StoreIds.coinsS, consumable: true);
      expect(plugin.autoConsume, isTrue);
      expect(await shop.unfinished(), isEmpty);
    });

    test('open purchases: unpaid and already delivered ones are left out', () async {
      plugin.play.past = [
        _play(StoreIds.coinsS, 'paid'),
        _play(StoreIds.coinsM, 'stuck', acknowledged: true),
        _play(StoreIds.coinsL, 'unpaid', state: PurchaseStateWrapper.pending),
        _play(StoreIds.starterPack, 'delivered', acknowledged: true),
        _play(StoreIds.vipMonthly, 'new-vip'),
      ];
      expect([for (final p in await shop.unfinished()) p.purchaseId], ['paid', 'stuck', 'new-vip']);
    });

    test('a purchase counts as delivered only once Google has it confirmed', () async {
      final got = <String, bool>{};
      final sub = shop.purchases.listen((l) => got.addAll({for (final p in l) p.purchaseId: p.delivered}));
      plugin.stream.add([
        _play(StoreIds.starterPack, 'old', acknowledged: true)..status = PurchaseStatus.restored,
        _play(StoreIds.starterPack, 'owed')..status = PurchaseStatus.restored,
      ]);
      await pumpEventQueue();
      expect(got, {'old': true, 'owed': false});
      await sub.cancel();
    });

    test('the Starter Pack and VIP are confirmed, not used up', () async {
      plugin.play.past = [_play(StoreIds.starterPack, 's1')];
      await shop.complete((await shop.unfinished()).single);
      expect(plugin.confirmed, ['s1']);
      expect(plugin.play.consumed, isEmpty);
    });

    test('a refused purchase stays unconfirmed so Google refunds it', () async {
      plugin.play.past = [_play(StoreIds.coinsS, 'g1')];
      await shop.reject((await shop.unfinished()).single);
      expect(plugin.confirmed, isEmpty);
      expect(plugin.play.consumed, isEmpty);
    });

    test('a failed use-up is reported; one already used up is fine', () async {
      plugin.play.past = [_play(StoreIds.coinsS, 'g1')];
      final p = (await shop.unfinished()).single;
      plugin.play.consumeAnswer = BillingResponse.serviceDisconnected;
      await expectLater(shop.complete(p), throwsStateError);
      plugin.play.consumeAnswer = BillingResponse.itemNotOwned;
      await shop.complete(p);
    });

    test('two purchases without an order number stay two purchases', () async {
      final ids = <String>[];
      final sub = shop.purchases.listen((l) => ids.addAll([for (final p in l) p.purchaseId]));
      addTearDown(sub.cancel);
      plugin.stream.add([_play(StoreIds.coinsS, ''), _play(StoreIds.coinsM, '')]);
      await settle();
      expect(ids.toSet(), hasLength(2));
      expect(ids, isNot(contains('')));
    });
  });
}
