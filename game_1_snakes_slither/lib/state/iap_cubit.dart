import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../data/save_store.dart';
import '../data/save_values.dart';
import '../logging/app_logger.dart';
import '../services/remote_config.dart';
import '../services/store_service.dart';
import '../services/time_guard.dart';
import 'ads_cubit.dart';
import 'progress_cubit.dart';
import 'wallet_cubit.dart';

/// What each store product grants.
class StoreCatalog {
  const StoreCatalog._();
  static const coins = {
    StoreIds.coinsS: 350,
    StoreIds.coinsM: 1000,
    StoreIds.coinsL: 2200,
    StoreIds.coinsXl: 5500,
  };
  static const starterCoins = 800;
  static const starterBoosters = {Booster.hint: 3, Booster.hammer: 2, Booster.shield: 2};

  /// Starter Pack is offered for 48 h after the first L15 clear.
  static Duration get starterWindow => Duration(hours: RemoteValues.i('starter_window_h'));
  static const starterUnlockLevel = 15;
}

/// One-off notes for the UI; the screen turns them into translated text.
enum IapMessage { failed, restored, restoreFailed, waiting, pendingVerify, unverified, thanks, nothingToRestore }

class IapState extends Equatable {
  const IapState({
    this.available = false,
    this.prices = const {},
    this.busy,
    this.granted = const {},
    this.starterBought = false,
    this.starterStartUtc,
    this.pending = const [],
    this.message,
  });

  /// Store reachable and products loaded.
  final bool available;
  final Map<String, String> prices;

  /// Product being bought right now.
  final String? busy;

  /// Purchase ids already delivered.
  final Set<String> granted;
  final bool starterBought;
  final DateTime? starterStartUtc;

  /// Purchases waiting for server verification (saved across launches).
  final List<Map<String, String>> pending;

  /// One-off note for the UI ("Purchases restored", "Verifying…").
  final IapMessage? message;

  IapState copyWith({
    bool? available,
    Map<String, String>? prices,
    String? Function()? busy,
    Set<String>? granted,
    bool? starterBought,
    DateTime? Function()? starterStartUtc,
    List<Map<String, String>>? pending,
    IapMessage? Function()? message,
  }) => IapState(
    available: available ?? this.available,
    prices: prices ?? this.prices,
    busy: busy != null ? busy() : this.busy,
    granted: granted ?? this.granted,
    starterBought: starterBought ?? this.starterBought,
    starterStartUtc: starterStartUtc != null ? starterStartUtc() : this.starterStartUtc,
    pending: pending ?? this.pending,
    message: message != null ? message() : this.message,
  );

  @override
  List<Object?> get props => [available, prices, busy, granted, starterBought, starterStartUtc, pending, message];
}

/// Store purchases: coin packs, the one-time Starter Pack and the VIP No-Ads
/// Pass. Nothing is granted until the receipt is verified on the server;
/// a purchase that can't be verified yet is kept and retried when the app
/// comes back to the front and on the next launch. The store is told
/// "delivered" only after the player got the items, so a purchase cut short at
/// any point is either sent again or refunded.
class IapCubit extends Cubit<IapState> {
  IapCubit(
    this._save,
    this._store,
    this._verifier,
    this._time,
    this._wallet,
    this._progress,
    this._ads, {
    this.onTrack,
  }) : super(_load(_save)) {
    _progressSub = _progress.stream.listen((p) => _maybeOpenStarter(p.highestCleared));
    _maybeOpenStarter(_progress.state.highestCleared);
  }

  static const _key = 'iap';
  final SaveStore _save;
  final StoreService _store;
  final PurchaseVerifier _verifier;
  final TimeGuard _time;
  final WalletCubit _wallet;
  final ProgressCubit _progress;
  final AdsCubit _ads;
  final void Function(String name, Map<String, Object> params)? onTrack;
  StreamSubscription<List<StorePurchase>>? _sub;
  StreamSubscription<ProgressState>? _progressSub;

  static IapState _load(SaveStore s) {
    final j = s.read(_key) ?? const {};
    return IapState(
      granted: {...j.listAt<String>('granted')},
      starterBought: j.boolAt('starterBought') ?? false,
      starterStartUtc: j.dateAt('starterStartUtc')?.toUtc(),
      pending: [
        // Without its product and order id a purchase can't be checked again.
        for (final p in j.listAt<Map<dynamic, dynamic>>('pending'))
          if (p['productId'] is String && p['purchaseId'] is String)
            {
              for (final e in p.entries)
                if (e.value case final String v) '${e.key}': v,
            },
      ],
    );
  }

  @override
  void onChange(Change<IapState> change) {
    super.onChange(change);
    final s = change.nextState;
    _save.write(_key, {
      'granted': s.granted.toList()..sort(),
      'starterBought': s.starterBought,
      'starterStartUtc': s.starterStartUtc?.toIso8601String(),
      'pending': s.pending,
    });
  }

  /// Purchases are handled strictly one after another: the store may send the
  /// same one twice, and the second must see that the first was paid out.
  Future<void> _queue = Future.value();

  /// Completes once every purchase handed over so far has been dealt with.
  @visibleForTesting
  Future<void> get idle => _queue;

  Future<void> _serial(Future<void> Function() job) => _queue = _queue.then((_) async {
    if (isClosed) return;
    try {
      await job();
    } catch (e) {
      AppLogger.instance.error('iap', LogCodes.iapPurchaseError, 'purchase handling failed', {'error': '$e'});
    }
  });

  /// Connects to the store (deferred until after the first frame).
  Future<void> init() async {
    _sub ??= _store.purchases.listen(_onPurchases);
    await refresh();
    await _refreshVip();
  }

  bool _refreshing = false;

  /// Loads the products if that hasn't worked yet and delivers purchases
  /// still open. Runs at launch and whenever the app comes back to the front.
  Future<void> refresh() async {
    if (_refreshing || isClosed) return;
    _refreshing = true;
    try {
      if (!state.available) await _loadProducts();
      var open = const <StorePurchase>[];
      try {
        open = await _store.unfinished();
      } catch (e) {
        AppLogger.instance.warn('iap', LogCodes.iapPurchaseError, 'open purchases not read', {'error': '$e'});
      }
      if (open.isNotEmpty) await _onPurchases(open);
      await retryPending(except: {for (final p in open) p.purchaseId});
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _loadProducts() async {
    try {
      if (!await _store.isAvailable()) return;
      final products = await _store.products(StoreIds.all);
      if (isClosed) return;
      _products = {for (final p in products) p.id: p};
      emit(state.copyWith(available: products.isNotEmpty, prices: {for (final p in products) p.id: p.price}));
    } catch (e) {
      AppLogger.instance.warn('iap', LogCodes.iapPurchaseError, 'store init failed', {'error': '$e'});
    }
  }

  void _maybeOpenStarter(int highest) {
    if (highest >= StoreCatalog.starterUnlockLevel && state.starterStartUtc == null && !state.starterBought) {
      emit(state.copyWith(starterStartUtc: () => _time.clock.now().toUtc()));
    }
  }

  /// Time left on the Starter Pack offer, or null when it isn't offered.
  Duration? starterLeft() {
    final start = state.starterStartUtc;
    if (start == null || state.starterBought) return null;
    final left = start.add(StoreCatalog.starterWindow).difference(_time.clock.now().toUtc());
    return left.isNegative ? null : left;
  }

  /// Store products with numeric price and currency (revenue analytics).
  Map<String, StoreProduct> _products = const {};

  /// Screen the purchase started from, per product, for the `purchase` event.
  final _sourceOf = <String, String>{};

  /// [source] is the screen that offered it (shop, starter_popup, vip).
  Future<void> buy(String productId, {String source = 'shop'}) async {
    if (!state.available || state.busy != null || !state.prices.containsKey(productId)) return;
    if (productId == StoreIds.starterPack && starterLeft() == null) return;
    if (productId == StoreIds.vipMonthly && _ads.vipPaid) return;
    _sourceOf[productId] = source;
    onTrack?.call('iap_start', {'product': productId, 'source': source});
    emit(state.copyWith(busy: () => productId, message: () => null));
    try {
      await _store.buy(productId, consumable: StoreIds.consumables.contains(productId));
    } catch (e) {
      AppLogger.instance.error('iap', LogCodes.iapPurchaseError, 'buy failed', {'product': productId, 'error': '$e'});
      onTrack?.call('iap_fail', {'product': productId, 'reason': 'error', 'source': source});
      emit(state.copyWith(busy: () => null, message: () => IapMessage.failed));
    }
  }

  /// Restored purchases seen since the last [restore] call.
  int _restoredSeen = 0;

  /// A background restore (VIP renewal check): no messages for the player.
  bool _silent = false;

  /// The store knows a VIP pass but the server couldn't be asked about it.
  bool _vipUnsure = false;
  Timer? _restoreCheck;

  /// How long the store gets to send restored purchases before the player
  /// is told there was nothing to restore.
  static const restoreWait = Duration(seconds: 4);

  Future<void> restore({bool silent = false}) async {
    _silent = silent;
    _restoredSeen = 0;
    _vipUnsure = false;
    if (!silent) emit(state.copyWith(message: () => null));
    try {
      await _store.restore();
      // Restored purchases arrive on the purchase stream; each one shows
      // its own "restored" note. Only an empty answer needs a message.
      _restoreCheck?.cancel();
      _restoreCheck = Timer(
        restoreWait,
        () => _serial(() async {
          if (!_silent && _restoredSeen == 0) emit(state.copyWith(message: () => IapMessage.nothingToRestore));
          _silent = false;
          // The store answered and there is no renewed pass: the offline
          // grace has nothing left to wait for.
          if (!_vipUnsure && _ads.state.vipActiveUntil != null && !_ads.vipPaid) _ads.setVipUntil(null);
        }),
      );
    } catch (e) {
      AppLogger.instance.error('iap', LogCodes.iapRestoreFailure, 'restore failed', {'error': '$e'});
      if (!silent) emit(state.copyWith(message: () => IapMessage.restoreFailed));
      _silent = false;
    }
  }

  /// A renewing VIP pass doesn't announce itself, so once the saved expiry
  /// has passed the store is asked again before ads come back.
  Future<void> _refreshVip() async {
    final until = _ads.state.vipActiveUntil;
    if (until == null || _ads.vipPaid) return;
    await restore(silent: true);
  }

  Future<void> _onPurchases(List<StorePurchase> list) => _serial(() async {
    for (final p in list) {
      if (isClosed) return;
      switch (p.status) {
        case StorePurchaseStatus.pending:
          // The payment finishes outside the app (cash, family approval);
          // the shop must not stay blocked meanwhile.
          emit(state.copyWith(busy: () => null, message: () => IapMessage.waiting));
        case StorePurchaseStatus.error || StorePurchaseStatus.canceled:
          onTrack?.call('iap_fail', {
            'product': p.productId,
            'reason': p.status == StorePurchaseStatus.canceled ? 'canceled' : 'error',
            'source': _sourceOf[p.productId] ?? 'unknown',
          });
          emit(state.copyWith(busy: () => null));
          await _close(p, delivered: false);
        case StorePurchaseStatus.purchased || StorePurchaseStatus.restored:
          await _handle(p);
      }
    }
  });

  /// Purchases as the store sent them this session. Only these can be marked
  /// delivered; a saved copy has lost the store's own object.
  final _live = <String, StorePurchase>{};

  /// Refused this session: Google Play keeps listing them until its refund.
  final _refused = <String>{};

  List<Map<String, String>> _pendingWithout(String id) => [
    for (final x in state.pending)
      if (x['purchaseId'] != id) x,
  ];

  /// Ends a purchase at the store. When this fails the store lists or sends
  /// the purchase again, and it is ended then.
  Future<void> _close(StorePurchase p, {required bool delivered}) async {
    try {
      if (delivered) {
        // The payout must be on disk before the store forgets the purchase.
        await _save.flush();
        await _store.complete(_live[p.purchaseId] ?? p);
      } else {
        await _store.reject(_live[p.purchaseId] ?? p);
      }
    } catch (e) {
      AppLogger.instance.warn('iap', LogCodes.iapFinishFailure, 'purchase not closed at the store', {
        'product': p.productId,
        'error': '$e',
      });
    }
  }

  Future<void> _handle(StorePurchase p) async {
    final restored = p.status == StorePurchaseStatus.restored;
    if (restored) _restoredSeen++;
    if (p.native != null) _live[p.purchaseId] = p;
    if (state.granted.contains(p.purchaseId)) {
      // A VIP pass seen again may carry a later renewal date.
      if (p.productId == StoreIds.vipMonthly) {
        final v = await _verifier.verify(p);
        if (isClosed) return;
        if (v.valid) _ads.setVipUntil(v.expiresUtc ?? _time.clock.now().toUtc().add(const Duration(days: 30)));
        if (v.retryLater) _vipUnsure = true;
      }
      await _close(p, delivered: true);
      if (isClosed) return;
      final note = restored && !_silent;
      emit(state.copyWith(busy: () => null, message: note ? () => IapMessage.restored : null));
      return;
    }
    if (!restored && _refused.contains(p.purchaseId)) return;
    // The Starter Pack stays owned for good, so the store returns it after a
    // reinstall too. Its coins and boosters were paid out back then. One still
    // waiting in this save is owed to the player whatever the store says.
    final waiting = state.pending.any((x) => x['purchaseId'] == p.purchaseId);
    if (p.productId == StoreIds.starterPack && p.delivered && !waiting) {
      emit(
        state.copyWith(
          granted: {...state.granted, p.purchaseId},
          starterBought: true,
          busy: () => null,
          message: restored && !_silent ? () => IapMessage.restored : null,
        ),
      );
      return;
    }
    // Saved before asking the server: the app may be closed while it waits.
    emit(
      state.copyWith(
        pending: [
          ..._pendingWithout(p.purchaseId),
          {'productId': p.productId, 'purchaseId': p.purchaseId, 'receipt': p.receipt, 'source': p.source},
        ],
      ),
    );
    final v = await _verifier.verify(p);
    if (isClosed) return;
    if (v.valid) {
      _grant(p, v);
      await _close(p, delivered: true);
    } else if (v.retryLater) {
      if (p.productId == StoreIds.vipMonthly) _vipUnsure = true;
      emit(state.copyWith(busy: () => null, message: _silent ? null : () => IapMessage.pendingVerify));
    } else {
      await _refuse(p);
    }
  }

  Future<void> _refuse(StorePurchase p) async {
    _refused.add(p.purchaseId);
    AppLogger.instance.error('iap', LogCodes.iapVerificationFailure, 'receipt rejected', {'product': p.productId});
    onTrack?.call('iap_fail', {
      'product': p.productId,
      'reason': 'not_verified',
      'source': _sourceOf[p.productId] ?? 'unknown',
    });
    emit(
      state.copyWith(
        pending: _pendingWithout(p.purchaseId),
        busy: () => null,
        message: _silent ? null : () => IapMessage.unverified,
      ),
    );
    await _close(p, delivered: false);
  }

  /// Verifies saved purchases again, leaving out those in [except].
  Future<void> retryPending({Set<String> except = const {}}) => _serial(() async {
    for (final x in List.of(state.pending)) {
      final p = StorePurchase(
        productId: x['productId']!,
        purchaseId: x['purchaseId']!,
        status: StorePurchaseStatus.purchased,
        receipt: x['receipt'] ?? '',
        source: x['source'] ?? '',
      );
      if (except.contains(p.purchaseId)) continue;
      if (state.granted.contains(p.purchaseId)) {
        emit(state.copyWith(pending: _pendingWithout(p.purchaseId)));
        continue;
      }
      final v = await _verifier.verify(p);
      if (isClosed) return;
      if (v.valid) {
        _grant(p, v);
        await _close(p, delivered: true);
        if (isClosed) return;
      } else if (!v.retryLater) {
        await _refuse(p);
      }
    }
  });

  void _grant(StorePurchase p, Verification v) {
    final coins = StoreCatalog.coins[p.productId];
    var starter = state.starterBought;
    if (coins != null) {
      _wallet.earn(coins, source: 'iap');
    } else if (p.productId == StoreIds.starterPack) {
      if (!state.starterBought) {
        _wallet.earn(StoreCatalog.starterCoins, source: 'starter_pack');
        StoreCatalog.starterBoosters.forEach(_wallet.grantBooster);
      }
      starter = true;
    } else if (p.productId == StoreIds.vipMonthly) {
      _ads.setVipUntil(v.expiresUtc ?? _time.clock.now().toUtc().add(const Duration(days: 30)));
    }
    final restored = p.status == StorePurchaseStatus.restored;
    onTrack?.call('iap_purchase', {'product': p.productId, 'restored': restored});
    final info = _products[p.productId];
    if (!restored && info != null && info.currency.isNotEmpty) {
      // GA4 revenue: Firebase's standard purchase event, verified purchases only.
      onTrack?.call('purchase', {
        'product': p.productId,
        'value': info.rawPrice,
        'currency': info.currency,
        'transaction_id': p.purchaseId,
        'source': _sourceOf[p.productId] ?? 'unknown',
      });
    }
    emit(
      state.copyWith(
        granted: {...state.granted, p.purchaseId},
        starterBought: starter,
        busy: () => null,
        pending: _pendingWithout(p.purchaseId),
        message: _silent ? null : () => p.status == StorePurchaseStatus.restored ? IapMessage.restored : IapMessage.thanks,
      ),
    );
  }

  @override
  Future<void> close() async {
    _restoreCheck?.cancel();
    await _sub?.cancel();
    await _progressSub?.cancel();
    return super.close();
  }
}
