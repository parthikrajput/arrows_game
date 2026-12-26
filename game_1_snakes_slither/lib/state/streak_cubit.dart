import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../data/save_store.dart';
import '../data/save_values.dart';
import '../services/time_guard.dart';
import '../services/analytics.dart';
import 'ads_cubit.dart';
import 'economy.dart';
import 'wallet_cubit.dart';

enum TrophyTier { bronze, silver, gold, platinum, diamond }

class StreakReward {
  const StreakReward({
    required this.day,
    required this.coins,
    this.booster,
    this.hasTrophy = false,
  });

  final int day;
  final int coins;
  final Booster? booster;
  final bool hasTrophy;
}

class StreakState extends Equatable {
  const StreakState({
    this.currentDay = 1,
    this.totalStreakDays = 0,
    this.trophyTier = TrophyTier.bronze,
    this.lastClearedDayKey = '',
    this.cycleSaverUsed = false,
    this.hasSaverOffer = false,
  });

  /// Day index in current 7-day cycle (1..7)
  final int currentDay;
  final int totalStreakDays;
  final TrophyTier trophyTier;
  final String lastClearedDayKey;
  final bool cycleSaverUsed;
  final bool hasSaverOffer;

  static const List<StreakReward> ladder = [
    StreakReward(day: 1, coins: 50),
    StreakReward(day: 2, coins: 75),
    StreakReward(day: 3, coins: 100, booster: Booster.hint),
    StreakReward(day: 4, coins: 150),
    StreakReward(day: 5, coins: 150, booster: Booster.shield),
    StreakReward(day: 6, coins: 200, booster: Booster.hammer),
    StreakReward(
      day: 7,
      coins: 450,
      booster: Booster.hint,
      hasTrophy: true,
    ),
  ];

  StreakReward get todayReward => ladder[(currentDay - 1).clamp(0, 6)];

  StreakState copyWith({
    int? currentDay,
    int? totalStreakDays,
    TrophyTier? trophyTier,
    String? lastClearedDayKey,
    bool? cycleSaverUsed,
    bool? hasSaverOffer,
  }) =>
      StreakState(
        currentDay: currentDay ?? this.currentDay,
        totalStreakDays: totalStreakDays ?? this.totalStreakDays,
        trophyTier: trophyTier ?? this.trophyTier,
        lastClearedDayKey: lastClearedDayKey ?? this.lastClearedDayKey,
        cycleSaverUsed: cycleSaverUsed ?? this.cycleSaverUsed,
        hasSaverOffer: hasSaverOffer ?? this.hasSaverOffer,
      );

  @override
  List<Object?> get props => [
        currentDay,
        totalStreakDays,
        trophyTier,
        lastClearedDayKey,
        cycleSaverUsed,
        hasSaverOffer,
      ];
}

/// Tracks the 7-Day Jungle Streak and Streak Saver Leaf.
class StreakCubit extends Cubit<StreakState> {
  StreakCubit(this._store, this._time, this._wallet, this._ads)
      : super(_load(_store, _time));

  static const _key = 'streak';

  /// Analytics hook (streak_update / streak_saver).
  Track? onTrack;
  final SaveStore _store;
  final TimeGuard _time;
  final WalletCubit _wallet;
  final AdsCubit _ads;

  /// The streak as seen on [day] (default today).
  static StreakState _load(SaveStore s, TimeGuard t, {String? day}) {
    final j = s.read(_key) ?? const {};
    final dayKey = day ?? t.dayKey();
    final lastKey = j.stringAt('lastClearedDayKey') ?? '';
    int currentDay = (j.intAt('currentDay') ?? 1).clamp(1, 7);
    final totalDays = j.intAt('totalStreakDays') ?? 0;
    final tierIdx = j.intAt('trophyTier') ?? 0;
    bool cycleSaverUsed = j.boolAt('cycleSaverUsed') ?? false;
    bool hasSaverOffer = false;

    if (lastKey.isNotEmpty && lastKey != dayKey) {
      final diffDays = TimeGuard.daysBetween(lastKey, dayKey);
      if (diffDays != null) {
        if (diffDays == 2 && !cycleSaverUsed) {
          // Missed exactly 1 day -> offer Streak Saver
          hasSaverOffer = true;
        } else if (diffDays > 1) {
          // Missed 2+ days or saver already used -> reset to Day 1
          currentDay = 1;
          cycleSaverUsed = false;
        }
      }
    }

    return StreakState(
      currentDay: currentDay,
      totalStreakDays: totalDays,
      trophyTier: TrophyTier.values[tierIdx.clamp(0, TrophyTier.values.length - 1)],
      lastClearedDayKey: lastKey,
      cycleSaverUsed: cycleSaverUsed,
      hasSaverOffer: hasSaverOffer,
    );
  }

  void _persist(StreakState s) {
    _store.write(_key, {
      'currentDay': s.currentDay,
      'totalStreakDays': s.totalStreakDays,
      'trophyTier': s.trophyTier.index,
      'lastClearedDayKey': s.lastClearedDayKey,
      'cycleSaverUsed': s.cycleSaverUsed,
    });
  }

  /// Re-reads the streak for today (app back in front, midnight passed).
  void refresh() {
    if (isClosed) return;
    final next = _load(_store, _time);
    if (next != state) emit(next);
  }

  /// The Leaf covers the missed day: it counts as yesterday's clear, so the
  /// saved streak also survives an app restart before today's Daily.
  void _saved() {
    final next = state.copyWith(
      hasSaverOffer: false,
      cycleSaverUsed: true,
      lastClearedDayKey: _time.yesterdayKey(),
    );
    emit(next);
    _persist(next);
  }

  /// Use Streak Saver Leaf via Rewarded Ad
  Future<bool> saveStreakWithAd() async {
    if (!state.hasSaverOffer) return false;
    final ok = await _ads.showRewarded('streak_saver');
    if (!ok || !state.hasSaverOffer) return false;
    onTrack?.call('streak_saver', {'via': 'ad', 'day': state.currentDay});
    _saved();
    return true;
  }

  /// Use Streak Saver Leaf via 200 coins
  bool saveStreakWithCoins() {
    if (!state.hasSaverOffer) return false;
    if (_wallet.state.coins < Economy.streakSaverCoins) return false;
    if (!_wallet.spend(Economy.streakSaverCoins, sink: 'streak_saver')) return false;
    onTrack?.call('streak_saver', {'via': 'coins', 'day': state.currentDay});
    _saved();
    return true;
  }

  /// Decline the Streak Saver offer, resetting the cycle to Day 1.
  void declineSaver() {
    if (!state.hasSaverOffer) return;
    onTrack?.call('streak_saver', {'via': 'decline', 'day': state.currentDay});
    _resetCycle();
  }

  /// Back to Day 1. The old clear date is dropped so the Saver isn't offered
  /// again for the same missed day.
  void _resetCycle() {
    final next = state.copyWith(
      currentDay: 1,
      hasSaverOffer: false,
      cycleSaverUsed: false,
      lastClearedDayKey: '',
    );
    emit(next);
    _persist(next);
  }

  /// The Daily of [day] was won (default today; the day before when its
  /// board was still open at midnight).
  StreakReward? onDailyCompleted({String? day}) {
    _time.observe();
    if (_time.isTimeTravel) return null;
    final key = day ?? _time.dayKey();
    final then = _load(_store, _time, day: key);
    // That day, or a later one, already counted.
    if (then.lastClearedDayKey.compareTo(key) >= 0) return null;
    emit(then);
    // Playing on without the Leaf means the missed day breaks the streak.
    if (state.hasSaverOffer) _resetCycle();

    final reward = state.todayReward;

    // Grant coins & boosters
    _wallet.earn(reward.coins, source: 'streak');
    if (reward.booster != null) {
      _wallet.grantBooster(reward.booster!, 1);
    }
    if (state.currentDay == 7) {
      // Day 7 bonus package: 1 Hint + 1 Shield + 1 Hammer
      _wallet.grantBooster(Booster.shield, 1);
      _wallet.grantBooster(Booster.hammer, 1);
    }

    // Advance trophy if completing Day 7
    TrophyTier nextTier = state.trophyTier;
    if (state.currentDay == 7) {
      final nextIdx = (state.trophyTier.index + 1).clamp(0, TrophyTier.values.length - 1);
      nextTier = TrophyTier.values[nextIdx];
    }

    final clearedDay = state.currentDay;
    final nextDay = state.currentDay >= 7 ? 1 : state.currentDay + 1;
    final nextState = state.copyWith(
      currentDay: nextDay,
      totalStreakDays: state.totalStreakDays + 1,
      trophyTier: nextTier,
      lastClearedDayKey: key,
      hasSaverOffer: false,
      cycleSaverUsed: state.currentDay >= 7 ? false : state.cycleSaverUsed,
    );

    emit(nextState);
    _persist(nextState);
    // day = the streak day just cleared (1…7); total = lifetime streak days.
    onTrack?.call('streak_update', {
      'day': clearedDay,
      'total_days': nextState.totalStreakDays,
      'trophy': nextTier.name,
    });
    refresh(); // back to how it looks today
    return reward;
  }
}
