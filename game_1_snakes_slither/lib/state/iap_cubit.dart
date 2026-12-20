import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../data/save_store.dart';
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
/// purchases that can't be verified yet are kept and retried on next launch.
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
      granted: {...((j['granted'] as List?) ?? const []).cast<String>()},
      starterBought: j['starterBought'] as bool? ?? false,
      starterStartUtc: DateTime.tryParse(j['starterStartUtc'] as String? ?? '')?.toUtc(),
      pending: [
        for (final p in (j['pending'] as List?) ?? const []) (p as Map).cast<String, String>(),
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

  /// Connects to the store (deferred until after the first frame).
  Future<void> init() async {
    _sub ??= _store.purchases.listen(_onPurchases);
    try {
      if (!await _store.isAvailable()) return;
      final products = await _store.products(StoreIds.all);
      _products = {for (final p in products) p.id: p};
      emit(state.copyWith(available: products.isNotEmpty, prices: {for (final p in products) p.id: p.price}));
    } catch (e) {
      AppLogger.instance.warn('iap', LogCodes.iapPurchaseError, 'store init failed', {'error': '$e'});
    }
    await retryPending();
    await _refreshVip();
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
    if (productId == StoreIds.vipMonthly && _ads.vipActive) return;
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
  Timer? _restoreCheck;

  /// How long the store gets to send restored purchases before the player
  /// is told there was nothing to restore.
  static const restoreWait = Duration(seconds: 4);

  Future<void> restore({bool silent = false}) async {
    _silent = silent;
    _restoredSeen = 0;
    if (!silent) emit(state.copyWith(message: () => null));
    try {
      await _store.restore();
      // Restored purchases arrive on the purchase stream; each one shows
      // its own "restored" note. Only an empty answer needs a message.
      _restoreCheck?.cancel();
      _restoreCheck = Timer(restoreWait, () {
        if (isClosed) return;
        if (!_silent && _restoredSeen == 0) emit(state.copyWith(message: () => IapMessage.nothingToRestore));
        _silent = false;
      });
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
    if (until == null || _ads.vipActive) return;
    await restore(silent: true);
  }

  Future<void> _onPurchases(List<StorePurchase> list) async {
    for (final p in list) {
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
          await _store.complete(p);
        case StorePurchaseStatus.purchased || StorePurchaseStatus.restored:
          await _handle(p);
      }
    }
  }

  Future<void> _handle(StorePurchase p) async {
    if (p.status == StorePurchaseStatus.restored) _restoredSeen++;
    if (state.granted.contains(p.purchaseId)) {
      // A VIP pass seen again may carry a later renewal date.
      if (p.productId == StoreIds.vipMonthly) {
        final v = await _verifier.verify(p);
        if (v.valid) _ads.setVipUntil(v.expiresUtc ?? _time.clock.now().toUtc().add(const Duration(days: 30)));
      }
      await _store.complete(p);
      final note = p.status == StorePurchaseStatus.restored && !_silent;
      emit(state.copyWith(busy: () => null, message: note ? () => IapMessage.restored : null));
      return;
    }
    final v = await _verifier.verify(p);
    if (v.valid) {
      _grant(p, v);
      await _store.complete(p);
    } else if (v.retryLater) {
      final keep = {'productId': p.productId, 'purchaseId': p.purchaseId, 'receipt': p.receipt, 'source': p.source};
      final pending = [
        for (final x in state.pending)
          if (x['purchaseId'] != p.purchaseId) x,
        keep,
      ];
      emit(state.copyWith(pending: pending, busy: () => null, message: () => IapMessage.pendingVerify));
      // Confirm with the store now: Google Play refunds a purchase left
      // unconfirmed for 3 days. The receipt is kept, and the coins are
      // paid once the server has verified it.
      await _store.complete(p);
    } else {
      AppLogger.instance.error('iap', LogCodes.iapVerificationFailure, 'receipt rejected', {'product': p.productId});
      onTrack?.call('iap_fail', {'product': p.productId, 'reason': 'not_verified', 'source': _sourceOf[p.productId] ?? 'unknown'});
      await _store.complete(p);
      emit(state.copyWith(busy: () => null, message: () => IapMessage.unverified));
    }
  }

  /// Verifies purchases saved from earlier launches.
  Future<void> retryPending() async {
    for (final x in List.of(state.pending)) {
      final p = StorePurchase(
        productId: x['productId']!,
        purchaseId: x['purchaseId']!,
        status: StorePurchaseStatus.purchased,
        receipt: x['receipt'] ?? '',
        source: x['source'] ?? '',
      );
      if (state.granted.contains(p.purchaseId)) continue;
      final v = await _verifier.verify(p);
      if (v.valid) _grant(p, v);
      if (v.valid || !v.retryLater) {
        emit(state.copyWith(pending: [for (final y in state.pending) if (y['purchaseId'] != p.purchaseId) y]));
      }
    }
  }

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
        pending: [for (final y in state.pending) if (y['purchaseId'] != p.purchaseId) y],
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
