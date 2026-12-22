import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/data/level_repository.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/features/gameplay/game_bloc.dart';
import 'package:snakes_slither/features/gameplay/play_tracker.dart';
import 'package:snakes_slither/services/analytics.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';

import 'game_bloc_test.dart' show InstantAds, tap;
import 'helpers.dart';

class RecordingBackend implements AnalyticsBackend {
  final events = <(String, Map<String, Object>)>[];
  final props = <String, String?>{};
  @override
  void logEvent(String name, Map<String, Object> params) => events.add((name, params));
  @override
  void setUserProperty(String name, String? value) => props[name] = value;
  bool? childDirected;
  @override
  void setChildDirected(bool on) => childDirected = on;
}

void main() {
  late SaveStore store;

  setUp(() async {
    store = await SaveStore.at(Directory.systemTemp.createTempSync('analytics').path);
  });

  group('wrapper', () {
    test('level number becomes text context; bools become yes/no; long text is trimmed', () {
      final p = Analytics.withContext({'level': 19, 'moves': 7, 'first_clear': true, 'note': 'x' * 150});
      expect(p['level_id'], '19');
      expect(p['tier'], 't1');
      expect(p['slot'], 'hard');
      expect(p.containsKey('level'), isFalse);
      expect(p['moves'], 7);
      expect(p['first_clear'], 'yes');
      expect((p['note']! as String).length, Analytics.maxTextLength);
    });

    test('tier and slot agree with every level in the level file', () {
      final raws = ((jsonDecode(File(LevelRepository.sourcePath).readAsStringSync()) as Map)['levels'] as List)
          .cast<Map<String, dynamic>>();
      for (final r in raws) {
        final n = r['level'] as int;
        expect(Analytics.slotOf(n), r['slot'], reason: 'L$n slot');
      }
      expect([1, 10, 11, 100, 101, 200, 201, 300, 301, 400, 401, 500].map(Analytics.tierOf), [
        'ftue', 'ftue', 't1', 't1', 't2', 't2', 't3', 't3', 't4', 't4', 't5', 't5', //
      ]);
    });

    test('every event and parameter name fits Firebase limits and naming', () {
      final reserved = RegExp(r'^(firebase_|google_|ga_)');
      for (final e in {...Analytics.core, ...Analytics.custom}) {
        expect(e.length, lessThanOrEqualTo(Analytics.maxNameLength), reason: e);
        expect(RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(e), isTrue, reason: e);
        expect(reserved.hasMatch(e), isFalse, reason: e);
      }
    });

    test('events wait for consent, then go out in order', () {
      final be = RecordingBackend();
      final a = Analytics(backend: be)
        ..log('ftue_step', {'step': '1_tap_to_slither'})
        ..setUserProperty('language', 'gu')
        ..log('level_start', {'level': 1});
      expect(be.events, isEmpty, reason: 'nothing before the age gate');
      a.setCollection(enabled: true);
      expect([for (final e in be.events) e.$1], ['ftue_step', 'level_start']);
      expect(be.props['language'], 'gu');
      a.log('level_win', {'level': 1});
      expect(be.events.last.$1, 'level_win');
    });

    test('consent given before Firebase starts: everything is held, then sent', () {
      final a = Analytics()
        ..setUserProperty('language', 'gu')
        ..log('ftue_step', {'step': '1_tap_to_slither'})
        ..setCollection(enabled: true) // returning player, age gate already done
        ..setUserProperty('device_tier', 'low')
        ..setChildDirected(true)
        ..log('level_start', {'level': 1});
      final be = RecordingBackend();
      a.backend = be;
      expect([for (final e in be.events) e.$1], ['ftue_step', 'level_start']);
      expect(be.props, {'language': 'gu', 'device_tier': 'low'});
      expect(be.childDirected, isTrue);
      a.log('level_win', {'level': 1});
      expect(be.events.last.$1, 'level_win', reason: 'after that, events go straight out');
    });

    test('Firebase starting before consent sends nothing early', () {
      final be = RecordingBackend();
      final a = Analytics()..log('level_start', {'level': 1});
      a.backend = be;
      expect(be.events, isEmpty);
      a.setCollection(enabled: true);
      expect(be.events, hasLength(1));
    });

    test('Share diagnostics off drops held and new events', () {
      final be = RecordingBackend();
      final a = Analytics(backend: be)..log('level_start', {'level': 1});
      a.setCollection(enabled: false);
      a.log('level_win', {'level': 1});
      expect(be.events, isEmpty);
    });

    test('attempt numbers survive an app restart and reset after a win', () {
      final first = Analytics(store: store);
      expect(first.nextAttempt('12'), 1);
      expect(first.nextAttempt('12'), 2);
      final relaunched = Analytics(store: store);
      expect(relaunched.nextAttempt('12'), 3);
      relaunched.resetAttempts('12');
      expect(relaunched.nextAttempt('12'), 1);
    });
  });

  group('gameplay', () {
    late WalletCubit wallet;
    late ProgressCubit progress;
    late Analytics analytics;

    setUp(() {
      wallet = WalletCubit(store);
      progress = ProgressCubit(store);
      analytics = Analytics(store: store)..setCollection(enabled: true);
      wallet.onTrack = analytics.log;
    });

    GameBloc bloc(int n) {
      final level = testLevels().load(n);
      return GameBloc(
        level: level,
        wallet: wallet,
        progress: progress,
        ads: AdsCubit(store, InstantAds(), TimeGuard(store, SystemClock()))..onTrack = analytics.log,
        hasNextLevel: true,
        tracker: PlayTracker.level(analytics, level),
      );
    }

    Map<String, Object> last(String name) => analytics.recent.lastWhere((e) => e.$1 == name).$2;

    test('a won level sends start then win with summary metrics', () async {
      final b = bloc(1);
      final level = b.state.level;
      for (final id in level.solution) {
        await tap(b, b.state.attempt.play.sim.snakeIndex(id));
      }
      expect(b.state.status, GameStatus.won);
      expect(last('level_start')['attempt'], 1);
      final win = last('level_win');
      expect(win['level_id'], '1');
      expect(win['stars'], '3');
      expect(win['moves'], level.solution.length);
      expect(win['moves_over_par'], 0);
      expect(win['first_clear'], 'yes');
      expect(win['duration_s'], isA<int>());
      expect(last('coins_earn')['source'], 'level_clear');
      await b.close();
      expect(analytics.recent.where((e) => e.$1 == 'level_quit'), isEmpty, reason: 'a win is not a quit');
    });

    test('leaving mid-level is a quit; restart is a quit and a new attempt', () async {
      var b = bloc(2);
      b.add(const Restarted());
      await pumpEventQueue();
      expect(last('level_quit')['reason'], 'restart');
      expect(last('level_start')['attempt'], 2);
      expect(last('level_start')['retry'], 'yes');
      await b.close();
      expect(last('level_quit')['reason'], 'exit');
      b = bloc(2);
      expect(last('level_start')['attempt'], 3, reason: 'counts until the level is won');
      await b.close();
    });

    test('running out of hearts reports the offer, then the choice', () async {
      final b = bloc(2);
      for (var i = 0; i < 3; i++) {
        final s = b.state.attempt.board.snakes.keys.firstWhere(
          (s) => b.state.attempt.play.sim.tapSnake(b.state.attempt.st, s).kind < 0,
        );
        await tap(b, s);
      }
      expect(b.state.status, GameStatus.secondChance);
      expect(last('out_of_hearts')['ad_offered'], 'yes');
      expect(last('ad_offer')['placement'], 'revive');
      b.add(const ReviveDeclined());
      await pumpEventQueue();
      final fail = last('level_fail');
      expect(fail['reason'], 'declined');
      expect(fail['hearts_lost'], 3);
      await b.close();
    });

    test('out of a booster: the sheet choice and "not enough coins" are reported', () {
      wallet.spend(wallet.state.coins);
      expect(wallet.buyBooster(Booster.hint, pack: false), isFalse);
      final miss = last('not_enough_coins');
      expect(miss['sink'], 'booster');
      expect(miss['item'], 'hint_1');
      expect(miss['have'], 0);
    });
  });
}
