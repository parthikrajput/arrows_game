import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/app/app.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/data/daily_level_factory.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/features/gameplay/game_bloc.dart';
import 'package:snakes_slither/services/audio_service.dart';
import 'package:snakes_slither/services/perf/perf.dart';
import 'package:snakes_slither/services/store_service.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/compliance_cubit.dart';
import 'package:snakes_slither/state/daily_cubit.dart';
import 'package:snakes_slither/state/iap_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/review_cubit.dart';
import 'package:snakes_slither/state/streak_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';
import 'package:snakes_slither/ui/popups/popups.dart';
import 'package:snakes_slither/ui/screens/rush_screen.dart';

import 'flow_test.dart' show InstantAds, go, read;
import 'game_bloc_test.dart' show blockedSnake;
import 'helpers.dart';
import 'iap_test.dart' show FakeClock, ScriptedVerifier;

/// Ads that load when the test says so.
class LoadingAds extends InstantAds {
  bool loaded = false;
  @override
  bool get rewardedReady => loaded;
  void load(bool on) {
    loaded = on;
    onRewardedChanged?.call();
  }
}

void main() {
  late SaveStore store;
  setUp(() async {
    GameBloc.useIsolateForHint = false;
    store = await SaveStore.at(Directory.systemTemp.createTempSync('medium').path);
  });

  Future<void> boot(WidgetTester t, {InstantAds? ads}) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(
      SnakesSlitherApp(
        store: store,
        levels: testLevels(),
        ads: ads ?? InstantAds(),
        audio: AudioService(enabled: false),
      ),
    );
    await t.pumpAndSettle();
  }

  Map<String, dynamic> cleared(int upTo, {int? rush}) => {
    'highestCleared': upTo,
    'bestStars': {for (var n = 1; n <= upTo; n++) '$n': 3},
    'pendingRush': rush,
  };

  group('M2: the Rush after the last level', () {
    testWidgets('Play on Home still opens it', (t) async {
      await t.runAsync(() async {
        await store.write('compliance', {'ageGateDone': true, 'underAge': false});
        await store.write('tutorial', {
          'seen': ['starter_popup'],
        });
        await store.write('progress', cleared(500, rush: 500));
      });
      await boot(t);
      await go(t, AppKeys.homePlay);
      expect(find.byType(RushIntroPopup), findsOneWidget);
    });

    testWidgets('closed on its results: Play opens Phase Complete, once', (t) async {
      await t.runAsync(() async {
        await store.write('compliance', {'ageGateDone': true, 'underAge': false});
        await store.write('tutorial', {
          'seen': ['starter_popup'],
        });
        await store.write('progress', cleared(500, rush: 500));
        final progress = ProgressCubit(store)..clearPendingRush();
        await progress.close();
      });
      await boot(t);
      await go(t, AppKeys.homePlay);
      expect(find.byKey(AppKeys.phaseCompleteScreen), findsOneWidget);
      expect(ProgressCubit(store).state.phaseCompletePending, isFalse);
    });

    testWidgets('without one, Play stays off once every level is cleared', (t) async {
      await t.runAsync(() async {
        await store.write('compliance', {'ageGateDone': true, 'underAge': false});
        await store.write('tutorial', {
          'seen': ['starter_popup'],
        });
        await store.write('progress', cleared(500));
      });
      await boot(t);
      await go(t, AppKeys.homePlay);
      expect(find.byKey(AppKeys.homeScreen), findsOneWidget);
    });
  });

  group('M3: a Daily played across midnight', () {
    late FakeClock clock;
    late TimeGuard time;
    late WalletCubit wallet;
    late ProgressCubit progress;
    late AdsCubit ads;
    late StreakCubit streak;
    late DailyCubit daily;
    setUp(() async {
      await store.write('progress', cleared(20));
      clock = FakeClock()..t = DateTime(2026, 11, 2, 23, 50); // Monday
      time = TimeGuard(store, clock);
      wallet = WalletCubit(store);
      progress = ProgressCubit(store);
      ads = AdsCubit(store, InstantAds(), time);
      streak = StreakCubit(store, time, wallet, ads);
      daily = DailyCubit(store, time, progress, wallet, streak);
    });

    void toTuesday() {
      clock.t = DateTime(2026, 11, 3, 0, 10);
      daily.refresh();
      streak.refresh();
    }

    test('pays for the day it was opened; the new Daily stays open', () {
      final opened = daily.state.dayKey;
      toTuesday();
      expect(daily.completeDaily(day: opened)?.streak?.day, 1);
      expect(daily.state.completed, isFalse);
      expect(daily.completeDaily(day: opened), isNull, reason: 'once only');
      expect(daily.completeDaily()?.streak?.day, 2, reason: 'the streak goes on');
      expect(daily.state.completed, isTrue);
      expect(daily.completeDaily(day: opened), isNull);
    });

    test('a streak from the day before is not broken by the late win', () {
      expect(daily.completeDaily()?.streak?.day, 1); // Monday
      clock.t = DateTime(2026, 11, 3, 23, 50);
      daily.refresh();
      final opened = daily.state.dayKey;
      clock.t = DateTime(2026, 11, 4, 0, 10);
      daily.refresh();
      streak.refresh();
      expect(streak.state.hasSaverOffer, isTrue, reason: 'Tuesday looks missed until the win');
      expect(daily.completeDaily(day: opened)?.streak?.day, 2);
      expect(streak.state.hasSaverOffer, isFalse);
      expect(streak.state.currentDay, 3);
    });

    test('its one ad revive stays used after midnight, the new Daily has its own', () {
      final b = GameBloc(
        level: DailyLevelFactory.buildDailyLevel(
          dayKey: daily.state.dayKey,
          date: clock.t,
          modifier: daily.state.modifier,
          highestCleared: 20,
        ),
        wallet: wallet,
        progress: progress,
        ads: ads,
        hasNextLevel: false,
        savesProgress: false,
        daily: daily,
      );
      daily.markAdRevive(day: b.dailyDay);
      toTuesday();
      expect(b.adReviveUsed, isTrue);
      expect(daily.state.adReviveUsed, isFalse);
      expect(b.dailyModifier, DailyModifier.classic);
    });

    test('day and rule follow the corrected clock', () {
      time.syncServerTime(DateTime(2026, 11, 3, 0, 30).toUtc()); // phone is 40 min slow
      daily.refresh();
      expect((daily.state.dayKey, daily.state.modifier), ('2026-11-03', DailyModifier.parMoves));
      expect(TimeGuard.keyOf(time.now()), daily.state.dayKey);
    });
  });

  group('M4: Watch ad wakes up when an ad has loaded', () {
    test('AdsCubit tells its listeners', () async {
      final net = LoadingAds();
      final ads = AdsCubit(store, net, TimeGuard(store, FakeClock()));
      expect(ads.state.rewardedReady, isFalse);
      net.load(true);
      expect(ads.state.rewardedReady, isTrue);
      net.load(false);
      expect(ads.state.rewardedReady, isFalse);
      await ads.close();
      net.load(true); // a late ad after the screen is gone
    });

    testWidgets('on the open Second Chance popup', (t) async {
      final net = LoadingAds();
      await t.runAsync(() async {
        await store.write('compliance', {'ageGateDone': true, 'underAge': false});
        await store.write('tutorial', {
          'seen': ['starter_popup'],
        });
        await store.write('progress', cleared(20));
      });
      await boot(t, ads: net);
      await go(t, AppKeys.homePlay);
      final b = read<GameBloc>(t, AppKeys.gameplayScreen);
      for (var i = 0; i < 3; i++) {
        b.add(SnakeTapped(blockedSnake(b)));
        // The bump animation ends on the board's own frames.
        for (var f = 0; f < 20 && (f == 0 || b.state.status == GameStatus.animating); f++) {
          await t.pump(const Duration(milliseconds: 100));
        }
      }
      expect(b.state.status, GameStatus.secondChance);
      await t.pump();
      SecondChancePopup popup() => t.widget(find.byType(SecondChancePopup));
      expect(popup().data.adAvailable, isFalse);
      net.load(true);
      await t.pump();
      await t.pump();
      expect(popup().data.adAvailable, isTrue);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('M5: damaged values in the save', () {
    const bad = <Object?>[
      'text',
      7,
      true,
      <Object?>[1, null],
      <String, Object?>{'a': 1},
    ];
    const fields = {
      'ads': ['wins', 'lastFullscreenUtc', 'today', 'dayKey', 'vipActiveUntil'],
      'shop': ['dayKey', 'freeCoinsUsed'],
      'iap': ['granted', 'starterBought', 'starterStartUtc', 'pending'],
      'daily': ['completedDayKey', 'adReviveDayKey'],
      'streak': ['lastClearedDayKey', 'currentDay', 'totalStreakDays', 'trophyTier', 'cycleSaverUsed'],
      'wheel': ['dayKey', 'freeUsed', 'adUsed'],
      'settings': ['sound', 'reducedMotion', 'shareDiagnostics', 'language'],
      'review': ['levelsPlayed', 'nextPromptAt', 'submitted', 'pending'],
      'tutorial': ['seen'],
      'time': ['lastTrustedUtc', 'serverSkewMs', 'installId'],
      'perf': ['tier', 'jankyLevels'],
      'analytics': ['attempts'],
      'wallet': ['coins', 'boosters', 'grantsGiven'],
      'progress': ['highestCleared', 'bestStars', 'pendingRush'],
    };

    for (final (i, v) in bad.indexed) {
      testWidgets('the app starts and plays with "$v" everywhere', (t) async {
        await t.runAsync(() async {
          for (final e in fields.entries) {
            await store.write(e.key, {for (final f in e.value) f: v});
          }
          await store.write('compliance', {'ageGateDone': true, 'underAge': false});
          // A number is a fair value for progress; keep the player at the start.
          if (i == 1) await store.write('progress', {'bestStars': v});
        });
        PerfSettings(store);
        await boot(t);
        expect(t.takeException(), isNull);
        expect(find.byKey(AppKeys.homeScreen), findsOneWidget);
      });
    }

    test('good values next to a bad one are kept', () async {
      await store.write('iap', {
        'granted': ['g1', 5],
        'starterBought': 'yes',
        'pending': [
          {'productId': StoreIds.coinsS, 'purchaseId': 'p1', 'receipt': 9},
          {'productId': StoreIds.coinsS},
          'x',
        ],
      });
      final time = TimeGuard(store, FakeClock());
      final wallet = WalletCubit(store);
      final iap = IapCubit(
        store,
        FakeStoreService(),
        ScriptedVerifier(),
        time,
        wallet,
        ProgressCubit(store),
        AdsCubit(store, InstantAds(), time),
      );
      expect(iap.state.granted, {'g1'});
      expect(iap.state.starterBought, isFalse);
      expect([for (final p in iap.state.pending) p['purchaseId']], ['p1']);
      final coins = wallet.state.coins;
      await iap.init();
      await iap.idle;
      expect(wallet.state.coins, coins + 350, reason: 'the paid pack still arrives');

      await store.write('review', {'levelsPlayed': 4, 'nextPromptAt': 'x'});
      expect((ReviewCubit(store, allowed: () => true).state.levelsPlayed, ReviewCubit(store, allowed: () => true).state.nextPromptAt), (4, 5));
    });

    test('a damaged age answer is asked again, never read as an adult', () async {
      await store.write('compliance', {'ageGateDone': true, 'underAge': 'true'});
      expect(ComplianceCubit(store).state.ageGateDone, isFalse);
      expect(ComplianceCubit(store).state.onlineRanksAllowed, isFalse);
      await store.write('compliance', {'ageGateDone': true, 'underAge': true});
      expect(ComplianceCubit(store).state, const ComplianceState(ageGateDone: true, underAge: true));
    });
  });
}
