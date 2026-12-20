// Regression tests for the bugs found in the December 2026 code audit.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/data/daily_level_factory.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/features/gameplay/game_bloc.dart';
import 'package:snakes_slither/services/ads_service.dart';
import 'package:snakes_slither/services/store_service.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/daily_cubit.dart';
import 'package:snakes_slither/state/iap_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/streak_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';

import 'helpers.dart';

class _Clock implements Clock {
  _Clock(this.t);
  DateTime t;
  @override
  DateTime now() => t;
}

/// A rewarded ad that stays on screen until the test closes it.
class _SlowAds extends AdsService {
  Completer<bool>? open;
  @override
  bool get rewardedReady => true;
  @override
  bool get interstitialReady => false;
  @override
  Future<bool> showRewarded(String placement) => (open = Completer<bool>()).future;
  @override
  Future<bool> showInterstitial() async => false;
}

class _RetryLater implements PurchaseVerifier {
  @override
  Future<Verification> verify(StorePurchase p) async => const Verification(valid: false, retryLater: true);
}

void main() {
  late SaveStore store;
  late _Clock clock;
  late TimeGuard time;
  late WalletCubit wallet;
  late ProgressCubit progress;
  late AdsCubit ads;
  late StreakCubit streak;
  late DailyCubit daily;

  setUp(() async {
    store = await SaveStore.at(Directory.systemTemp.createTempSync('audit').path);
    clock = _Clock(DateTime(2026, 11, 4, 10)); // a Wednesday
    time = TimeGuard(store, clock);
    wallet = WalletCubit(store);
    progress = ProgressCubit(store);
    ads = AdsCubit(store, FakeAdsService(), time);
    streak = StreakCubit(store, time, wallet, ads);
    daily = DailyCubit(store, time, progress, wallet, streak);
    GameBloc.useIsolateForHint = false;
  });

  /// Plays the stored solution of [b]'s level, finishing every animation.
  Future<void> solve(GameBloc b) async {
    for (final id in b.state.level.solution) {
      final a = b.state.attempt;
      final s = a.play.sim.snakeIndex(id);
      b.add(s >= 0 ? SnakeTapped(s) : ObstacleTapped(a.play.sim.mechIndex(id)));
      await pumpEventQueue();
      final m = b.state.motion;
      if (m != null) {
        b.add(AnimationCompleted(m.id));
        await pumpEventQueue();
      }
    }
  }

  Future<void> tapAndFinish(GameBloc b, int snake) async {
    b.add(SnakeTapped(snake));
    await pumpEventQueue();
    final m = b.state.motion;
    if (m != null) {
      b.add(AnimationCompleted(m.id));
      await pumpEventQueue();
    }
  }

  group('Daily', () {
    Level dailyLevel(DailyModifier m) => DailyLevelFactory.buildDailyLevel(
      dayKey: '2026-11-04',
      date: DateTime(2026, 11, 4),
      modifier: m,
      highestCleared: 200,
      levels: testLevels(),
    );

    GameBloc dailyBloc(Level level, {AdsService? adsService}) => GameBloc(
      level: level,
      wallet: wallet,
      progress: progress,
      ads: AdsCubit(store, adsService ?? FakeAdsService(), time),
      hasNextLevel: false,
      savesProgress: false,
      daily: daily,
      startHearts: daily.state.initialHearts,
      boosterLevel: progress.state.nextLevel,
    );

    test('a Daily win never counts as a level, pays no level coins, saves no stars', () async {
      final b = dailyBloc(dailyLevel(DailyModifier.classic));
      final coins = wallet.state.coins;
      await solve(b);
      expect(b.state.status, GameStatus.won);
      expect(b.state.result!.clearCoins, 0);
      expect(b.state.result!.starBonus, 0);
      expect(wallet.state.coins, coins);
      expect(progress.state.bestStars, isEmpty);
      expect(progress.state.highestCleared, 0);
    });

    test('One Heart starts every attempt with 1 heart, also after Retry', () async {
      expect(daily.state.modifier, DailyModifier.oneHeart);
      final b = dailyBloc(dailyLevel(DailyModifier.oneHeart));
      expect(b.state.attempt.hearts, 1);
      b.add(const Restarted());
      await pumpEventQueue();
      expect(b.state.attempt.hearts, 1);
    });

    test('the same day builds the same board; Fog Day uses a Jungle Mist level', () {
      final a = dailyLevel(DailyModifier.classic);
      final b = dailyLevel(DailyModifier.classic);
      expect(a.solution, b.solution);
      expect(dailyLevel(DailyModifier.fogDay).mechanicTypes, contains('M010'));
      expect(dailyLevel(DailyModifier.keyHunt).mechanicTypes, contains('M004'));
    });

    test('the ad revive is per day, not shared by every Daily', () async {
      daily.markAdRevive();
      expect(daily.state.adReviveUsed, isTrue);
      clock.t = clock.t.add(const Duration(days: 1));
      daily.refresh();
      expect(daily.state.adReviveUsed, isFalse);
    });

    test('unlocks as soon as L15 is cleared, without a restart', () async {
      expect(daily.state.unlocked, isFalse);
      for (var n = 1; n <= 15; n++) {
        progress.levelWon(n, 3);
      }
      await pumpEventQueue();
      expect(daily.state.unlocked, isTrue);
    });

    test('rolls over at midnight while the app stays open', () {
      for (var n = 1; n <= 15; n++) {
        progress.levelWon(n, 3);
      }
      expect(daily.completeDaily(), isNotNull);
      expect(daily.state.completed, isTrue);
      clock.t = clock.t.add(const Duration(days: 1));
      daily.refresh();
      expect(daily.state.completed, isFalse);
    });

    test('moving the clock back pays no Daily or streak rewards', () {
      clock.t = clock.t.add(const Duration(days: 1));
      time.observe();
      clock.t = clock.t.subtract(const Duration(days: 1));
      final coins = wallet.state.coins;
      expect(daily.completeDaily(), isNull);
      expect(streak.onDailyCompleted(), isNull);
      expect(wallet.state.coins, coins);
    });
  });

  group('Streak Saver', () {
    test('playing on after a missed day without the Leaf starts again at Day 1', () {
      streak.onDailyCompleted(); // Day 1
      clock.t = clock.t.add(const Duration(days: 1));
      streak.onDailyCompleted(); // Day 2
      clock.t = clock.t.add(const Duration(days: 2)); // one day missed
      streak.refresh();
      expect(streak.state.hasSaverOffer, isTrue);
      final r = streak.onDailyCompleted();
      expect(r!.day, 1);
      expect(streak.state.currentDay, 2);
    });

    test('a saved streak survives an app restart on the same day', () {
      streak.onDailyCompleted();
      clock.t = clock.t.add(const Duration(days: 2));
      streak.refresh();
      expect(streak.saveStreakWithCoins(), isTrue);
      final reopened = StreakCubit(store, time, wallet, ads);
      expect(reopened.state.currentDay, 2);
      expect(reopened.state.hasSaverOffer, isFalse);
    });

    test('a declined offer is not offered again after a restart', () {
      streak.onDailyCompleted();
      clock.t = clock.t.add(const Duration(days: 2));
      streak.refresh();
      streak.declineSaver();
      final reopened = StreakCubit(store, time, wallet, ads);
      expect(reopened.state.hasSaverOffer, isFalse);
      expect(reopened.state.currentDay, 1);
    });

    test('day gaps ignore daylight-saving changes', () {
      expect(TimeGuard.daysBetween('2026-03-07', '2026-03-09'), 2);
      expect(TimeGuard.daysBetween('2026-10-31', '2026-11-02'), 2);
    });
  });

  group('Gameplay', () {
    test('Par Moves: a bonk saved by the Shell still costs the third star', () async {
      wallet.grantBooster(Booster.shield, 1);
      final b = GameBloc(
        level: testLevels().load(2),
        wallet: wallet,
        progress: progress,
        ads: ads,
        hasNextLevel: false,
        savesProgress: false,
        boosterLevel: 20,
        parMovesForThreeStars: true,
      );
      b.add(const BoosterPressed(Booster.shield));
      await pumpEventQueue();
      await tapAndFinish(b, 0); // red is blocked: absorbed bonk, +1 move
      expect(b.state.attempt.heartsLost, 0);
      await solve(b);
      expect(b.state.status, GameStatus.won);
      expect(b.state.attempt.stars, 3);
      expect(b.state.result!.stars, 2);
    });

    test('"No thanks" during the revive ad is ignored; the ad decides', () async {
      final slow = _SlowAds();
      final b = GameBloc(
        level: testLevels().load(2),
        wallet: wallet,
        progress: progress,
        ads: AdsCubit(store, slow, time),
        hasNextLevel: false,
      );
      for (var i = 0; i < 3; i++) {
        await tapAndFinish(b, 0);
      }
      expect(b.state.status, GameStatus.secondChance);
      b.add(const ReviveWithAd());
      await pumpEventQueue();
      expect(b.state.adBusy, isTrue);
      b.add(const ReviveDeclined());
      await pumpEventQueue();
      expect(b.state.status, GameStatus.secondChance);
      slow.open!.complete(true);
      await pumpEventQueue();
      expect(b.state.status, GameStatus.playing);
      expect(b.state.attempt.hearts, 1);
    });

    test('an ad that ends after a restart revives nothing', () async {
      final slow = _SlowAds();
      final b = GameBloc(
        level: testLevels().load(2),
        wallet: wallet,
        progress: progress,
        ads: AdsCubit(store, slow, time),
        hasNextLevel: false,
      );
      for (var i = 0; i < 3; i++) {
        await tapAndFinish(b, 0);
      }
      b.add(const ReviveWithAd());
      await pumpEventQueue();
      b.add(const Restarted());
      await pumpEventQueue();
      slow.open!.complete(true);
      await pumpEventQueue();
      expect(b.state.attempt.adRevives, 0);
      expect(progress.state.adReviveUsed, isEmpty);
    });

    test('a Hint found for an older board is dropped and not charged', () async {
      GameBloc.useIsolateForHint = true;
      addTearDown(() => GameBloc.useIsolateForHint = false);
      wallet.grantBooster(Booster.hint, 1);
      final b = GameBloc(
        level: testLevels().load(45),
        wallet: wallet,
        progress: progress,
        ads: ads,
        hasNextLevel: false,
      );
      // Leave the stored solution by exiting a snake other than solution.first.
      final a = b.state.attempt;
      final off = a.board.snakes.keys.firstWhere(
        (s) => a.play.sim.tapSnake(a.st, s).kind == 0 && a.play.lv.snakes[s].id != b.state.level.solution.first,
      );
      await tapAndFinish(b, off);
      final hintsBefore = wallet.state.count(Booster.hint);
      final next = b.state.attempt.board.snakes.keys.first;
      // Press the Firefly and move straight away, while the search still runs.
      b.add(const BoosterPressed(Booster.hint));
      b.add(SnakeTapped(next));
      final moving = await b.stream.firstWhere((s) => s.motion != null);
      expect(moving.hintBusy, isTrue);
      b.add(AnimationCompleted(moving.motion!.id));
      await Future<void>.delayed(const Duration(seconds: 2)); // let the search answer
      await pumpEventQueue();
      expect(b.state.hintBusy, isFalse);
      expect(b.state.hintSnakeId, isNull);
      expect(wallet.state.count(Booster.hint), hintsBefore);
    });

    test('a won Golden Rush level is remembered until the round is played', () async {
      final repo = testLevels();
      for (var n = 1; n <= 24; n++) {
        progress.levelWon(n, 3);
      }
      final b = GameBloc(level: repo.load(25), wallet: wallet, progress: progress, ads: ads, hasNextLevel: true);
      await solve(b);
      expect(b.state.result!.rushNext, isTrue);
      expect(progress.state.pendingRush, 25);
      expect(ProgressCubit(store).state.pendingRush, 25, reason: 'kept across launches');
      progress.clearPendingRush();
      expect(progress.state.pendingRush, isNull);
    });
  });

  group('Saves', () {
    test('old Daily entries saved as level 0 are dropped and not counted', () {
      final p = ProgressState.fromJson({
        'highestCleared': 2,
        'bestStars': {'0': 3, '1': 3, '2': 2},
        'adReviveUsed': [0, 2],
      });
      expect(p.bestStars.containsKey(0), isFalse);
      expect(p.totalStars(), 5);
      expect(p.adReviveUsed, {2});
    });

    test('an unknown booster name in the wallet does not stop the game', () {
      final w = WalletState.fromJson({
        'coins': 50,
        'boosters': {'hint': 2, 'rocket': 9},
        'grantsGiven': ['shield', 'laser'],
      });
      expect(w.coins, 50);
      expect(w.count(Booster.hint), 2);
      expect(w.grantsGiven, {Booster.shield});
    });
  });

  test('a purchase waiting for verification is still confirmed with the store', () async {
    final shop = FakeStoreService();
    final iap = IapCubit(store, shop, _RetryLater(), time, wallet, progress, ads);
    await iap.init();
    await iap.buy(StoreIds.coinsS);
    await pumpEventQueue();
    expect(iap.state.pending, hasLength(1));
    expect(shop.completed, hasLength(1), reason: 'unconfirmed Play purchases are refunded after 3 days');
    expect(iap.state.message, IapMessage.pendingVerify);
    expect(iap.state.busy, isNull);
  });
}
