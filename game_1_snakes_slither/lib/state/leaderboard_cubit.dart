import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/leaderboard_entry.dart';
import '../services/leaderboard_service.dart';

typedef LeaderboardFetcher = Future<LeaderboardFetchResult> Function(LeaderboardTab tab, int myValue);

class LeaderboardState extends Equatable {
  const LeaderboardState({
    this.tab = LeaderboardTab.highestLevel,
    this.loading = false,
    this.failed = false,
    this.entries,
    this.userRank,
  });

  final LeaderboardTab tab;
  final bool loading;
  final bool failed;
  final List<LeaderboardEntry>? entries;
  final int? userRank;

  LeaderboardState copyWith({
    LeaderboardTab? tab,
    bool? loading,
    bool? failed,
    List<LeaderboardEntry>? Function()? entries,
    int? Function()? userRank,
  }) =>
      LeaderboardState(
        tab: tab ?? this.tab,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        entries: entries != null ? entries() : this.entries,
        userRank: userRank != null ? userRank() : this.userRank,
      );

  @override
  List<Object?> get props => [tab, loading, failed, entries, userRank];
}

/// Manages leaderboard tab selection and remote fetching so the screen stays
/// purely presentational.
class LeaderboardCubit extends Cubit<LeaderboardState> {
  LeaderboardCubit({
    required this.highestLevel,
    required this.totalStars,
    required this.streakDays,
    LeaderboardFetcher? fetcher,
    bool allowed = true,
  })  : _fetcher = !allowed
            ? null
            : fetcher ??
                (LeaderboardService.isSupported
                    ? ((tab, myValue) => LeaderboardService.fetchLeaderboard(tab, myValue: myValue))
                    : null),
        super(const LeaderboardState());

  final int highestLevel;
  final int totalStars;
  final int streakDays;
  final LeaderboardFetcher? _fetcher;

  int _request = 0;

  bool get isSupported => _fetcher != null;

  int _myValueFor(LeaderboardTab tab) => switch (tab) {
    LeaderboardTab.highestLevel => highestLevel,
    LeaderboardTab.totalStars => totalStars,
    LeaderboardTab.streakDays => streakDays,
  };

  Future<void> selectTab(LeaderboardTab tab) async {
    if (state.tab == tab && state.entries != null) return;
    emit(state.copyWith(tab: tab));
    await load();
  }

  Future<void> load() async {
    final fetch = _fetcher;
    if (fetch == null) return;
    final request = ++_request;
    final tab = state.tab;
    emit(state.copyWith(
      loading: true,
      failed: false,
      entries: () => null,
      userRank: () => null,
    ));
    try {
      final res = await fetch(tab, _myValueFor(tab));
      if (isClosed || request != _request) return;
      emit(state.copyWith(
        loading: false,
        entries: () => res.top50,
        userRank: () => res.userRank,
      ));
    } catch (_) {
      if (isClosed || request != _request) return;
      emit(state.copyWith(
        loading: false,
        failed: true,
      ));
    }
  }
}
