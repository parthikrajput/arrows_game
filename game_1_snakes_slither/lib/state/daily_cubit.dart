import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/save_store.dart';
import '../data/save_values.dart';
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
    this.ruleLevel = 0,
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

  /// Highest cleared level when today's Daily was first seen. Today's rule
  /// and board are chosen from it, so more progress can't change them.
  final int ruleLevel;

  DailyState copyWith({
    String? dayKey,
    DailyModifier? modifier,
    bool? completed,
    bool? unlocked,
    int? initialHearts,
    bool? adReviveUsed,
    bool? timeLocked,
    int? ruleLevel,
  }) =>
      DailyState(
        dayKey: dayKey ?? this.dayKey,
        modifier: modifier ?? this.modifier,
        completed: completed ?? this.completed,
        unlocked: unlocked ?? this.unlocked,
        initialHearts: initialHearts ?? this.initialHearts,
        adReviveUsed: adReviveUsed ?? this.adReviveUsed,
        timeLocked: timeLocked ?? this.timeLocked,
        ruleLevel: ruleLevel ?? this.ruleLevel,
      );

  @override
  List<Object?> get props => [dayKey, modifier, completed, unlocked, initialHearts, adReviveUsed, timeLocked, ruleLevel];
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
    _lockRule();
    // Clearing L15 takes effect right away.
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
    final completed = (j.stringAt('completedDayKey') ?? '') == dayKey;
    final unlocked = p.state.highestCleared >= unlockAfterLevel;

    final locked = unlocked && j.stringAt('ruleDayKey') == dayKey ? j.intAt('ruleLevel') : null;
    final ruleLevel = locked ?? p.state.highestCleared;
    final modifier = _determineModifier(t.now(), ruleLevel);
    final hearts = modifier == DailyModifier.oneHeart ? 1 : 3;

    return DailyState(
      dayKey: dayKey,
      modifier: modifier,
      completed: completed,
      unlocked: unlocked,
      initialHearts: hearts,
      adReviveUsed: (j.stringAt('adReviveDayKey') ?? '') == dayKey,
      timeLocked: t.isTimeTravel,
      ruleLevel: ruleLevel,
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

  /// Modifier of another local [date] at the current progress (today keeps
  /// the rule it already has).
  DailyModifier modifierFor(DateTime date) => _determineModifier(
    date,
    TimeGuard.keyOf(date) == state.dayKey ? state.ruleLevel : _progress.state.highestCleared,
  );

  void _persist({String? completedDayKey, String? adReviveDayKey}) {
    final j = _store.read(_key) ?? const {};
    _store.write(_key, {
      ...j,
      'completedDayKey': completedDayKey ?? j.stringAt('completedDayKey') ?? '',
      'adReviveDayKey': adReviveDayKey ?? j.stringAt('adReviveDayKey') ?? '',
    });
  }

  /// Fixes today's rule and board the first time the open Daily is seen.
  void _lockRule() {
    if (!state.unlocked || state.timeLocked) return;
    final j = _store.read(_key) ?? const {};
    if (j.stringAt('ruleDayKey') == state.dayKey && j.intAt('ruleLevel') != null) return;
    _store.write(_key, {...j, 'ruleDayKey': state.dayKey, 'ruleLevel': state.ruleLevel});
  }

  /// Re-reads the day, unlock and clock lock. Called when progress changes,
  /// when the app comes back to the front and when local midnight passes.
  void refresh() {
    if (isClosed) return;
    final next = _load(_store, _time, _progress);
    if (next != state) emit(next);
    _lockRule();
  }

  /// Kept for callers that only care about the L15 unlock.
  void checkUnlock() => refresh();

  /// The Daily of [day] (default today) used its one ad revive. A board
  /// opened before midnight keeps its own day.
  void markAdRevive({String? day}) {
    final key = day ?? state.dayKey;
    _persist(adReviveDayKey: key);
    if (key == state.dayKey) emit(state.copyWith(adReviveUsed: true));
  }

  bool reviveUsedOn(String day) => _store.read(_key)?['adReviveDayKey'] == day;

  /// Marks the Daily of [day] done (the day its board was opened, default
  /// today: a win after midnight leaves the new day's Daily open), pays the daily coins and advances the streak.
  /// Returns what was paid, or null when nothing was. Pays nothing while the
  /// device clock has been moved back, so changing the date can't replay a
  /// Daily for its rewards.
  DailyPayout? completeDaily({String? day}) {
    _time.observe();
    refresh();
    final key = day ?? state.dayKey;
    final last = _store.read(_key)?.stringAt('completedDayKey') ?? '';
    // Day keys sort by date. Each day pays once, and never an older one later.
    if (state.timeLocked || last.compareTo(key) >= 0) return null;

    final coins = Economy.dailyClearCoins;
    _wallet.earn(coins, source: 'daily');
    final streak = _streak.onDailyCompleted(day: key);

    _persist(completedDayKey: key);
    if (key == state.dayKey) emit(state.copyWith(completed: true));
    return DailyPayout(clearCoins: coins, streak: streak);
  }

  @override
  Future<void> close() async {
    await _progressSub?.cancel();
    return super.close();
  }
}
