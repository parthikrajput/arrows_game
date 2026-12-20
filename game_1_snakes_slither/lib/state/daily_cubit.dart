import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/save_store.dart';
import '../services/time_guard.dart';
import 'economy.dart';
import 'progress_cubit.dart';
import 'streak_cubit.dart';
import 'wallet_cubit.dart';

enum DailyModifier {
  classic('Classic', 'Standard rules; clear all snakes.'),
  parMoves('Par Moves', 'Finish within par moves for 3 stars!'),
  oneHeart('One Heart', 'Only 1 heart! Tread carefully.'),
  fogDay('Fog Day', 'Jungle mist covers parts of the board.'),
  keyHunt('Key Hunt', 'Collect keys to open bamboo cages.'),
  bigBoard('Big Board', 'An expanded garden grid.'),
  miniBoss('Mini Boss', 'Grumpy Mongoose blocks the paths.');

  const DailyModifier(this.label, this.description);
  final String label;
  final String description;
}

class DailyState extends Equatable {
  const DailyState({
    required this.dayKey,
    required this.modifier,
    this.completed = false,
    this.unlocked = false,
    this.initialHearts = 3,
    this.adReviveUsed = false,
    this.timeLocked = false,
  });

  final String dayKey;
  final DailyModifier modifier;
  final bool completed;
  final bool unlocked;
  final int initialHearts;

  /// Today's Daily already used its one ad revive.
  final bool adReviveUsed;

  /// The device clock was moved back: no Daily rewards until it is right.
  final bool timeLocked;

  DailyState copyWith({
    String? dayKey,
    DailyModifier? modifier,
    bool? completed,
    bool? unlocked,
    int? initialHearts,
    bool? adReviveUsed,
    bool? timeLocked,
  }) =>
      DailyState(
        dayKey: dayKey ?? this.dayKey,
        modifier: modifier ?? this.modifier,
        completed: completed ?? this.completed,
        unlocked: unlocked ?? this.unlocked,
        initialHearts: initialHearts ?? this.initialHearts,
        adReviveUsed: adReviveUsed ?? this.adReviveUsed,
        timeLocked: timeLocked ?? this.timeLocked,
      );

  @override
  List<Object?> get props => [dayKey, modifier, completed, unlocked, initialHearts, adReviveUsed, timeLocked];
}

/// What clearing today's Daily paid.
class DailyPayout {
  const DailyPayout({required this.clearCoins, this.streak});
  final int clearCoins;

  /// The streak day just cleared and its reward (null if already paid today).
  final StreakReward? streak;
}

/// Manages Daily Jungle Challenge state, modifiers, and daily completion.
class DailyCubit extends Cubit<DailyState> {
  DailyCubit(this._store, this._time, this._progress, this._wallet, this._streak)
      : super(_load(_store, _time, _progress)) {
    // Clearing L15 (or a later modifier level) takes effect right away.
    _progressSub = _progress.stream.listen((_) => refresh());
  }

  static const _key = 'daily';
  static const unlockAfterLevel = 15;
  final SaveStore _store;
  final TimeGuard _time;
  final ProgressCubit _progress;
  final WalletCubit _wallet;
  final StreakCubit _streak;
  StreamSubscription<ProgressState>? _progressSub;

  static DailyState _load(SaveStore s, TimeGuard t, ProgressCubit p) {
    final j = s.read(_key) ?? const {};
    final dayKey = t.dayKey();
    final completed = (j['completedDayKey'] as String? ?? '') == dayKey;
    final unlocked = p.state.highestCleared >= unlockAfterLevel;

    final modifier = _determineModifier(t.clock.now(), p.state.highestCleared);
    final hearts = modifier == DailyModifier.oneHeart ? 1 : 3;

    return DailyState(
      dayKey: dayKey,
      modifier: modifier,
      completed: completed,
      unlocked: unlocked,
      initialHearts: hearts,
      adReviveUsed: (j['adReviveDayKey'] as String? ?? '') == dayKey,
      timeLocked: t.isTimeTravel,
    );
  }

  static DailyModifier _determineModifier(DateTime date, int highestCleared) {
    switch (date.weekday) {
      case DateTime.monday:
        return DailyModifier.classic;
      case DateTime.tuesday:
        return DailyModifier.parMoves;
      case DateTime.wednesday:
        return DailyModifier.oneHeart;
      case DateTime.thursday:
        return highestCleared >= 101 ? DailyModifier.fogDay : DailyModifier.classic;
      case DateTime.friday:
        return highestCleared >= 41 ? DailyModifier.keyHunt : DailyModifier.classic;
      case DateTime.saturday:
        return DailyModifier.bigBoard;
      case DateTime.sunday:
        return highestCleared >= 491 ? DailyModifier.miniBoss : DailyModifier.classic;
      default:
        return DailyModifier.classic;
    }
  }

  void _persist(DailyState s) {
    _store.write(_key, {
      'completedDayKey': s.completed ? s.dayKey : '',
      'adReviveDayKey': s.adReviveUsed ? s.dayKey : '',
    });
  }

  /// Re-reads the day, unlock and clock lock. Called when progress changes,
  /// when the app comes back to the front and when local midnight passes.
  void refresh() {
    if (isClosed) return;
    final next = _load(_store, _time, _progress);
    if (next != state) emit(next);
  }

  /// Kept for callers that only care about the L15 unlock.
  void checkUnlock() => refresh();

  void markAdRevive() {
    final next = state.copyWith(adReviveUsed: true);
    emit(next);
    _persist(next);
  }

  /// Marks today's Daily done, pays the daily coins and advances the streak.
  /// Returns what was paid, or null when nothing was. Pays nothing while the
  /// device clock has been moved back, so changing the date can't replay a
  /// Daily for its rewards.
  DailyPayout? completeDaily() {
    _time.observe();
    refresh();
    if (state.timeLocked || state.completed) return null;

    final coins = Economy.dailyClearCoins;
    _wallet.earn(coins, source: 'daily');
    final streak = _streak.onDailyCompleted();

    final next = state.copyWith(completed: true);
    emit(next);
    _persist(next);
    return DailyPayout(clearCoins: coins, streak: streak);
  }

  @override
  Future<void> close() async {
    await _progressSub?.cancel();
    return super.close();
  }
}
