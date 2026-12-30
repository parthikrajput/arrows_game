import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/models/leaderboard_entry.dart';
import 'package:snakes_slither/state/compliance_cubit.dart';
import 'package:snakes_slither/state/leaderboard_cubit.dart';

void main() {
  test('online Ranks only for players 13+ who answered the age question', () {
    expect(const ComplianceState().onlineRanksAllowed, isFalse, reason: 'before the age gate');
    expect(const ComplianceState(ageGateDone: true, underAge: true).onlineRanksAllowed, isFalse);
    expect(const ComplianceState(ageGateDone: true).onlineRanksAllowed, isTrue);
  });

  test('the saved age answer is read the same way the cubit reads it', () async {
    final store = await SaveStore.at(Directory.systemTemp.createTempSync('ranks').path);
    expect(ComplianceCubit.readFrom(store).onlineRanksAllowed, isFalse);
    final cubit = ComplianceCubit(store)..submitBirthYear(2018, currentYear: 2026);
    await pumpEventQueue();
    expect(ComplianceCubit.readFrom(store).onlineRanksAllowed, isFalse);
    cubit.submitBirthYear(1990, currentYear: 2026);
    await pumpEventQueue();
    expect(ComplianceCubit.readFrom(store).onlineRanksAllowed, isTrue);
  });

  test('a child never fetches the online list', () async {
    var calls = 0;
    Future<LeaderboardFetchResult> fetch(LeaderboardTab tab, int value) async {
      calls++;
      return const LeaderboardFetchResult(top50: []);
    }

    final child = LeaderboardCubit(highestLevel: 5, totalStars: 12, streakDays: 1, fetcher: fetch, allowed: false);
    await child.load();
    expect(calls, 0);
    expect(child.isSupported, isFalse, reason: "the screen shows only the player's own numbers");

    final teen = LeaderboardCubit(highestLevel: 5, totalStars: 12, streakDays: 1, fetcher: fetch);
    await teen.load();
    expect(calls, 1);
  });
}
