import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/save_store.dart';

class ProgressState extends Equatable {
  const ProgressState({
    this.highestCleared = 0,
    this.bestStars = const {},
    this.threeStarBonusClaimed = const {},
    this.adReviveUsed = const {},
    this.pendingRush,
    this.phaseCompletePending = false,
  });

  final int highestCleared;
  final Map<int, int> bestStars;
  final Set<int> threeStarBonusClaimed;

  /// One ad revive per level number; not reset by restart, reset on clear.
  final Set<int> adReviveUsed;

  /// Golden Slither Rush earned after this level and not played yet. Kept
  /// across launches so closing the app mid-way doesn't lose the round.
  final int? pendingRush;

  /// The Rush after the last level is over, but the Phase Complete screen has
  /// not been shown yet. Kept across launches like [pendingRush].
  final bool phaseCompletePending;

  int get nextLevel => highestCleared + 1;
  bool isCleared(int level) => bestStars.containsKey(level);
  int starsFor(int level) => bestStars[level] ?? 0;
  bool isUnlocked(int level) => level >= 1 && level <= nextLevel;

  /// Stars of numbered levels 1…[upTo] (the Daily is not a level).
  int totalStars({int upTo = 500}) =>
      bestStars.entries.where((e) => e.key >= 1 && e.key <= upTo).fold(0, (a, e) => a + e.value);

  Map<String, dynamic> toJson() => {
    'highestCleared': highestCleared,
    'bestStars': {for (final e in bestStars.entries) '${e.key}': e.value},
    'threeStarBonusClaimed': threeStarBonusClaimed.toList(),
    'adReviveUsed': adReviveUsed.toList(),
    'pendingRush': pendingRush,
    'phaseCompletePending': phaseCompletePending,
  };

  /// Tolerant of damaged values. Level 0 entries were written by older
  /// builds that saved the Daily as a level; they are dropped here.
  factory ProgressState.fromJson(Map<String, dynamic> j) {
    Set<int> ints(Object? v) => {
      for (final x in (v is List ? v : const [])) if (x is int && x >= 1) x,
    };
    final stars = <int, int>{};
    final raw = j['bestStars'];
    if (raw is Map) {
      for (final e in raw.entries) {
        final n = int.tryParse('${e.key}');
        final s = e.value;
        if (n != null && n >= 1 && s is int) stars[n] = s.clamp(0, 3);
      }
    }
    final rush = j['pendingRush'];
    return ProgressState(
      highestCleared: j['highestCleared'] is int ? j['highestCleared'] as int : 0,
      bestStars: stars,
      threeStarBonusClaimed: ints(j['threeStarBonusClaimed']),
      adReviveUsed: ints(j['adReviveUsed']),
      pendingRush: rush is int && rush >= 1 ? rush : null,
      phaseCompletePending: j['phaseCompletePending'] == true,
    );
  }

  ProgressState copyWith({
    int? highestCleared,
    Map<int, int>? bestStars,
    Set<int>? threeStarBonusClaimed,
    Set<int>? adReviveUsed,
    int? Function()? pendingRush,
    bool? phaseCompletePending,
  }) => ProgressState(
    highestCleared: highestCleared ?? this.highestCleared,
    bestStars: bestStars ?? this.bestStars,
    threeStarBonusClaimed: threeStarBonusClaimed ?? this.threeStarBonusClaimed,
    adReviveUsed: adReviveUsed ?? this.adReviveUsed,
    pendingRush: pendingRush != null ? pendingRush() : this.pendingRush,
    phaseCompletePending: phaseCompletePending ?? this.phaseCompletePending,
  );

  @override
  List<Object?> get props => [
    highestCleared,
    bestStars,
    threeStarBonusClaimed,
    adReviveUsed,
    pendingRush,
    phaseCompletePending,
  ];
}

/// What a win changed, so the reward screen knows what to show.
class ClearRecord {
  const ClearRecord({required this.firstClear, required this.firstThreeStar});
  final bool firstClear;
  final bool firstThreeStar;
}

class ProgressCubit extends Cubit<ProgressState> {
  ProgressCubit(this._store) : super(_load(_store));

  static const _key = 'progress';
  final SaveStore _store;

  static ProgressState _load(SaveStore s) {
    final j = s.read(_key);
    return j == null ? const ProgressState() : ProgressState.fromJson(j);
  }

  @override
  void onChange(Change<ProgressState> change) {
    super.onChange(change);
    _store.write(_key, change.nextState.toJson());
  }

  /// Stars only ever go up; the ★★★ bonus is paid once per level.
  ClearRecord levelWon(int level, int stars) {
    final firstClear = !state.isCleared(level);
    final firstThreeStar = stars == 3 && !state.threeStarBonusClaimed.contains(level);
    final best = stars > state.starsFor(level) ? stars : state.starsFor(level);
    emit(
      state.copyWith(
        highestCleared: level > state.highestCleared ? level : state.highestCleared,
        bestStars: {...state.bestStars, level: best},
        threeStarBonusClaimed: firstThreeStar ? {...state.threeStarBonusClaimed, level} : null,
        adReviveUsed: {...state.adReviveUsed}..remove(level),
      ),
    );
    return ClearRecord(firstClear: firstClear, firstThreeStar: firstThreeStar);
  }

  void markAdRevive(int level) =>
      emit(state.copyWith(adReviveUsed: {...state.adReviveUsed, level}));

  void setPendingRush(int afterLevel) => emit(state.copyWith(pendingRush: () => afterLevel));

  /// Last level of the phase; Phase Complete follows its Rush.
  static const lastLevel = 500;

  void clearPendingRush() {
    final rush = state.pendingRush;
    if (rush == null) return;
    emit(state.copyWith(pendingRush: () => null, phaseCompletePending: rush >= lastLevel ? true : null));
  }

  void phaseCompleteShown() {
    if (state.phaseCompletePending) emit(state.copyWith(phaseCompletePending: false));
  }
}
