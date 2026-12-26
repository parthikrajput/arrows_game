import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/app/app.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/features/gameplay/game_bloc.dart';
import 'package:snakes_slither/features/rush/rush_cubit.dart';
import 'package:snakes_slither/services/analytics.dart';
import 'package:snakes_slither/services/audio_service.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/compliance_cubit.dart';
import 'package:snakes_slither/state/daily_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/streak_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';
import 'package:snakes_slither/ui/popups/popups.dart';
import 'package:snakes_slither/ui/screens/rush_screen.dart';

import 'analytics_test.dart' show RecordingBackend;
import 'flow_test.dart' show InstantAds, go, read;
import 'helpers.dart';
import 'meta_test.dart' show FakeClock;

/// An interstitial that is ready but may fail to show.
class FlakyAds extends InstantAds {
  bool shows = false;
  @override
  bool get interstitialReady => true;
  @override
  Future<bool> showInterstitial() async => shows;
}

void main() {
  late SaveStore store;
  setUp(() async {
    GameBloc.useIsolateForHint = false;
    store = await SaveStore.at(Directory.systemTemp.createTempSync('low').path);
  });

  Future<RecordingBackend> boot(WidgetTester t, {required int cleared, int? rush}) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.runAsync(() async {
      await store.write('compliance', {'ageGateDone': true, 'underAge': false});
      await store.write('tutorial', {
        'seen': ['starter_popup'],
      });
      await store.write('progress', {
        'highestCleared': cleared,
        'bestStars': {for (var n = 1; n <= cleared; n++) '$n': 3},
        'pendingRush': rush,
      });
    });
    final backend = RecordingBackend();
    await t.pumpWidget(
      SnakesSlitherApp(
        store: store,
        levels: testLevels(),
        ads: InstantAds(),
        audio: AudioService(enabled: false),
        analytics: Analytics(backend: backend),
      ),
    );
    await t.pumpAndSettle();
    return backend;
  }

  Future<GameBloc> play(WidgetTester t, int level) async {
    GoRouter.of(t.element(find.byKey(AppKeys.homeScreen))).go('/play/$level');
    await t.pumpAndSettle();
    return read<GameBloc>(t, AppKeys.gameplayScreen);
  }

  /// Opens the mini shop for [b]: none left, enough coins.
  Future<WalletCubit> openMiniShop(WidgetTester t, GameBloc bloc, Booster b) async {
    final wallet = read<WalletCubit>(t, AppKeys.gameplayScreen)..earn(5000, source: 'test');
    while (wallet.state.count(b) > 0) {
      wallet.consumeBooster(b);
    }
    bloc.add(BoosterPressed(b));
    await t.pumpAndSettle();
    expect(find.byType(MiniShopSheet), findsOneWidget);
    return wallet;
  }

  test('L1: ad_show is sent only for an interstitial that showed', () async {
    final net = FlakyAds();
    final events = <String>[];
    final ads = AdsCubit(store, net, TimeGuard(store, FakeClock(DateTime(2026, 11, 2, 12))))
      ..onTrack = (name, _) => events.add(name);
    const win = WinContext(level: 40);
    for (var i = 0; i < 20 && !ads.shouldShowInterstitial(win); i++) {
      ads.recordWin(win);
    }
    expect(ads.shouldShowInterstitial(win), isTrue);
    await ads.maybeShowInterstitial(win);
    expect(events, isNot(contains('ad_show')));
    net.shows = true;
    await ads.maybeShowInterstitial(win);
    expect(events.where((e) => e == 'ad_show'), hasLength(1));
  });

  test('L2: a player who may still be 12 counts as a child', () {
    final c = ComplianceCubit(store)..submitBirthYear(2013, currentYear: 2026);
    expect(c.state.underAge, isTrue);
    c.submitBirthYear(2012, currentYear: 2026);
    expect(c.state.underAge, isFalse);
  });

  group('L3: today\'s Daily rule', () {
    late FakeClock clock;
    late ProgressCubit progress;
    late WalletCubit wallet;

    DailyCubit daily() {
      final time = TimeGuard(store, clock);
      return DailyCubit(store, time, progress, wallet, StreakCubit(store, time, wallet, AdsCubit(store, InstantAds(), time)));
    }

    void clear(int from, int to) {
      for (var n = from; n <= to; n++) {
        progress.levelWon(n, 3);
      }
    }

    setUp(() {
      clock = FakeClock(DateTime(2026, 11, 6, 12)); // Friday
      progress = ProgressCubit(store);
      wallet = WalletCubit(store);
    });

    test('stays the same all day, also after a restart', () async {
      clear(1, 40);
      final d = daily();
      expect((d.state.modifier, d.state.ruleLevel), (DailyModifier.classic, 40));
      clear(41, 45);
      await pumpEventQueue();
      expect((d.state.modifier, d.state.ruleLevel), (DailyModifier.classic, 40));
      d.markAdRevive();
      final again = daily();
      expect((again.state.modifier, again.state.ruleLevel), (DailyModifier.classic, 40));
      expect(again.modifierFor(clock.t), DailyModifier.classic);

      clock.t = DateTime(2026, 11, 13, 12); // next Friday
      again.refresh();
      expect((again.state.modifier, again.state.ruleLevel), (DailyModifier.keyHunt, 45));
    });

    test('is not fixed before the Daily unlocks', () async {
      clear(1, 10);
      final d = daily();
      clear(11, 15);
      await pumpEventQueue();
      expect((d.state.unlocked, d.state.ruleLevel), (true, 15));
    });
  });

  testWidgets('L4: Skip on the Rush intro is logged and uses up the round', (t) async {
    final log = await boot(t, cleared: 25, rush: 25);
    final progress = read<ProgressCubit>(t, AppKeys.homeScreen);
    await go(t, AppKeys.homePlay);
    expect(find.byType(RushIntroPopup), findsOneWidget);
    await go(t, AppKeys.rushIntroSkip);
    final ends = log.events.where((e) => e.$1 == 'rush_end').toList();
    expect(ends, hasLength(1));
    expect((ends.single.$2['skipped'], ends.single.$2['coins']), ('yes', 0));
    expect(progress.state.pendingRush, isNull);
    expect(read<GameBloc>(t, AppKeys.gameplayScreen).state.level.number, 26);
  });

  testWidgets('L5: a booster bought in the mini shop is used right away', (t) async {
    await boot(t, cleared: 30);
    final bloc = await play(t, 30);
    var wallet = await openMiniShop(t, bloc, Booster.shield);
    t.widget<MiniShopSheet>(find.byType(MiniShopSheet)).onBuySingle();
    await t.pumpAndSettle();
    expect(find.byType(MiniShopSheet), findsNothing);
    expect(bloc.state.attempt.shieldActive, isTrue);
    expect(wallet.state.count(Booster.shield), 0);

    wallet = await openMiniShop(t, bloc, Booster.hammer);
    t.widget<MiniShopSheet>(find.byType(MiniShopSheet)).onBuyPack();
    await t.pumpAndSettle();
    expect(bloc.state.status, GameStatus.hammerTarget);
    expect(wallet.state.count(Booster.hammer), 3, reason: 'charged when it lands');
  });

  testWidgets('L6: Back closes the mini shop, the next Back pauses', (t) async {
    final log = await boot(t, cleared: 30);
    final bloc = await play(t, 30);
    final wallet = await openMiniShop(t, bloc, Booster.hint);
    final coins = wallet.state.coins;
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(MiniShopSheet), findsNothing);
    expect((bloc.state.status, wallet.state.coins), (GameStatus.playing, coins));
    expect(log.events.where((e) => e.$1 == 'booster_out').single.$2['choice'], 'dismiss');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(bloc.state.status, GameStatus.paused);
  });

  testWidgets('L7: Hammer targeting goes on after a pause', (t) async {
    await boot(t, cleared: 30);
    final bloc = await play(t, 30);
    read<WalletCubit>(t, AppKeys.gameplayScreen).grantBooster(Booster.hammer, 1);
    bloc.add(const BoosterPressed(Booster.hammer));
    await t.pumpAndSettle();
    bloc.add(const Paused());
    await t.pumpAndSettle();
    expect(bloc.state.status, GameStatus.paused);
    bloc.add(const Resumed());
    await t.pumpAndSettle();
    expect(bloc.state.status, GameStatus.hammerTarget);
  });

  test('L8: a round without snakes is not a full clear', () {
    RushState round(int total) => RushState(
      level: 25,
      phase: RushPhase.playing,
      board: testLevels().load(1).board,
      total: total,
    );
    expect((round(0).fullClear, round(0).bonus), (false, 0));
    expect(round(3).copyWith(cleared: 3).fullClear, isTrue);
  });
}
