import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../data/save_store.dart';
import '../services/analytics.dart';
import 'economy.dart';

class WalletState extends Equatable {
  const WalletState({
    this.coins = Economy.startingCoins,
    this.boosters = const {},
    this.grantsGiven = const {},
  });

  final int coins;
  final Map<Booster, int> boosters;

  /// Tutorial grants already paid, so replays never pay twice.
  final Set<Booster> grantsGiven;

  int count(Booster b) => boosters[b] ?? 0;

  Map<String, dynamic> toJson() => {
    'coins': coins,
    'boosters': {for (final e in boosters.entries) e.key.name: e.value},
    'grantsGiven': [for (final b in grantsGiven) b.name],
  };

  /// Unknown booster names or wrong types (a damaged or newer save) are
  /// skipped instead of stopping the app from starting.
  factory WalletState.fromJson(Map<String, dynamic> j) {
    Booster? named(Object? n) => Booster.values.where((b) => b.name == n).firstOrNull;
    final rawBoosters = j['boosters'];
    final rawGrants = j['grantsGiven'];
    final coins = j['coins'];
    return WalletState(
      coins: coins is int && coins >= 0 ? coins : Economy.startingCoins,
      boosters: {
        if (rawBoosters is Map)
          for (final e in rawBoosters.entries)
            if (named(e.key) case final b? when e.value is int) b: (e.value as int).clamp(0, 1 << 30),
      },
      grantsGiven: {
        if (rawGrants is List)
          for (final n in rawGrants) ?named(n),
      },
    );
  }

  WalletState copyWith({int? coins, Map<Booster, int>? boosters, Set<Booster>? grantsGiven}) =>
      WalletState(
        coins: coins ?? this.coins,
        boosters: boosters ?? this.boosters,
        grantsGiven: grantsGiven ?? this.grantsGiven,
      );

  @override
  List<Object?> get props => [coins, boosters, grantsGiven];
}

class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._store) : super(_load(_store));

  static const _key = 'wallet';
  final SaveStore _store;

  static WalletState _load(SaveStore s) {
    final j = s.read(_key);
    return j == null ? const WalletState() : WalletState.fromJson(j);
  }

  @override
  void onChange(Change<WalletState> change) {
    super.onChange(change);
    _store.write(_key, change.nextState.toJson());
  }

  /// Analytics hook (coins_earn / coins_spend / not_enough_coins).
  Track? onTrack;

  /// [source] says where the coins came from (level_clear, gift, rush, …).
  void earn(int n, {String source = 'other'}) {
    if (n <= 0) return;
    emit(state.copyWith(coins: state.coins + n));
    onTrack?.call('coins_earn', {'source': source, 'amount': n, 'balance': state.coins});
  }

  /// False (and no change) when the player can't afford it. [sink] says what
  /// the coins were for (booster, heart_refill, streak_saver).
  bool spend(int n, {String sink = 'other', String item = ''}) {
    if (n > state.coins) {
      onTrack?.call('not_enough_coins', {'sink': sink, 'item': item, 'need': n, 'have': state.coins});
      return false;
    }
    emit(state.copyWith(coins: state.coins - n));
    onTrack?.call('coins_spend', {'sink': sink, 'item': item, 'amount': n, 'balance': state.coins});
    return true;
  }

  bool consumeBooster(Booster b) {
    if (state.count(b) <= 0) return false;
    emit(state.copyWith(boosters: {...state.boosters, b: state.count(b) - 1}));
    return true;
  }

  void grantBooster(Booster b, int n) =>
      emit(state.copyWith(boosters: {...state.boosters, b: state.count(b) + n}));

  bool buyBooster(Booster b, {required bool pack}) {
    final price = (pack ? Economy.packPrice : Economy.singlePrice)[b]!;
    if (!spend(price, sink: 'booster', item: '${b.name}_${pack ? 3 : 1}')) return false;
    grantBooster(b, pack ? 3 : 1);
    return true;
  }

  /// Pays the booster tutorial grant once, when its unlock level is reached.
  void grantTutorialBoosters(int level) {
    for (final b in Booster.values) {
      if (level >= Economy.unlockLevel[b]! && !state.grantsGiven.contains(b)) {
        emit(
          state.copyWith(
            boosters: {...state.boosters, b: state.count(b) + Economy.tutorialGrant[b]!},
            grantsGiven: {...state.grantsGiven, b},
          ),
        );
      }
    }
  }
}
