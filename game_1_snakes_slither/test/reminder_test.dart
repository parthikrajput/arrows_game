import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/app/app.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/services/ads_service.dart';
import 'package:snakes_slither/services/audio_service.dart';
import 'package:snakes_slither/services/reminder_service.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/compliance_cubit.dart';
import 'package:snakes_slither/state/daily_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/reminder_cubit.dart';
import 'package:snakes_slither/state/reminder_plan.dart';
import 'package:snakes_slither/state/streak_cubit.dart';
import 'package:snakes_slither/state/tutorial_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';

import 'helpers.dart';

class _Clock implements Clock {
  _Clock(this.current);
  DateTime current;
  @override
  DateTime now() => current;
}

class _FakeReminders implements ReminderService {
  bool permission = true;
  String? launch;
  void Function(String)? tap;
  int calls = 0;
  List<ReminderMessage> waiting = [];

  @override
  bool get supported => true;
  @override
  Future<void> start(void Function(String payload) onTap) async => tap = onTap;
  @override
  Future<bool> requestPermission() async => permission;
  @override
  Future<bool> allowed() async => permission;
  @override
  Future<void> openSystemSettings() async {}
  @override
  Future<String?> launchPayload() async => launch;
  @override
  Future<void> replaceAll(List<ReminderMessage> messages, {required String channelName}) async {
    calls++;
    waiting = messages;
  }
}

void main() {
  late Directory temp;
  late SaveStore store;
  late _Clock clock;
  late _FakeReminders phone;
  late DailyCubit daily;
  late StreakCubit streak;
  late ReminderCubit cubit;

  void open() {
    final time = TimeGuard(store, clock);
    final wallet = WalletCubit(store);
    final progress = ProgressCubit(store);
    streak = StreakCubit(store, time, wallet, AdsCubit(store, FakeAdsService(), time));
    daily = DailyCubit(store, time, progress, wallet, streak);
    cubit = ReminderCubit(
      store,
      phone,
      time,
      daily,
      streak,
      ComplianceCubit(store),
      texts: (r) => (r.kind.name, '${r.streakDay}'),
      channelName: () => 'c',
    );
  }

  List<String> plan() => [for (final m in phone.waiting) '${m.payload} ${m.when.hour}'];

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('reminder_test_');
    store = await SaveStore.at(temp.path);
    clock = _Clock(DateTime(2026, 11, 2, 9)); // Monday
    phone = _FakeReminders();
    final p = ProgressCubit(store);
    for (var n = 1; n <= 15; n++) {
      p.levelWon(n, 3);
    }
    ComplianceCubit(store).submitBirthYear(1990, currentYear: 2026);
    await pumpEventQueue();
  });

  group('plan', () {
    test('clearing the Daily: streak warning, then Saver, then Dailies; never two a day', () async {
      open();
      await cubit.onVisible();
      await cubit.turnOn(via: 'settings');
      expect(plan().first, 'dailyReady|2026-11-02 10');
      daily.completeDaily();
      await pumpEventQueue();
      expect(plan(), [
        'streakEnding|2026-11-03 19',
        'streakSaver|2026-11-04 10',
        'dailyReady|2026-11-05 10',
        'dailyReady|2026-11-06 10',
        'dailyReady|2026-11-07 10',
        'dailyReady|2026-11-08 10',
      ]);
      expect(phone.waiting.first.body, '2');
    });

    test('after Day 7 there is no streak to lose', () {
      open();
      final r = ReminderPlan.build(
        now: clock.now(),
        todayKey: '2026-11-02',
        daily: daily.state,
        streak: const StreakState(currentDay: 1, lastClearedDayKey: '2026-11-01'),
        modifierFor: daily.modifierFor,
      );
      expect(r.map((e) => e.kind).toSet(), {ReminderKind.dailyReady});
    });

    test('no Saver reminder once the Saver was used', () {
      open();
      final r = ReminderPlan.build(
        now: clock.now(),
        todayKey: '2026-11-02',
        daily: daily.state,
        streak: const StreakState(currentDay: 3, lastClearedDayKey: '2026-11-01', cycleSaverUsed: true),
        modifierFor: daily.modifierFor,
      );
      expect(r.map((e) => e.kind).take(2), [ReminderKind.streakEnding, ReminderKind.dailyReady]);
    });

    test('nothing before L15 or with the clock moved back', () {
      open();
      for (final d in [daily.state.copyWith(unlocked: false), daily.state.copyWith(timeLocked: true)]) {
        final r = ReminderPlan.build(
          now: clock.now(),
          todayKey: '2026-11-02',
          daily: d,
          streak: streak.state,
          modifierFor: daily.modifierFor,
        );
        expect(r, isEmpty);
      }
    });

    test('a day that had its reminder gets no second one', () async {
      open();
      await cubit.onVisible();
      await cubit.turnOn(via: 'settings');
      daily.completeDaily();
      await pumpEventQueue();
      // The Saver reminder shows on the 4th at 10; the player saves the streak.
      clock.current = DateTime(2026, 11, 4, 11);
      open();
      await cubit.onVisible();
      expect(streak.state.hasSaverOffer, isTrue);
      WalletCubit(store).earn(1000, source: 'test');
      streak.saveStreakWithCoins();
      await pumpEventQueue();
      expect(plan().where((p) => p.contains('2026-11-04')), isEmpty);
    });
  });

  group('switch', () {
    test('off by default; turning off clears everything', () async {
      open();
      await cubit.onVisible();
      expect(cubit.state.enabled, isFalse);
      expect(phone.waiting, isEmpty);
      await cubit.turnOn(via: 'settings');
      expect(phone.waiting, isNotEmpty);
      await cubit.turnOff(via: 'settings');
      expect(phone.waiting, isEmpty);
    });

    test('blocked by Android stays off; allowing it in phone settings turns it on', () async {
      open();
      phone.permission = false;
      await cubit.onVisible();
      expect(await cubit.turnOn(via: 'settings'), isFalse);
      expect(cubit.state.enabled, isFalse);
      await cubit.openSystemSettings();
      phone.permission = true;
      await cubit.onVisible();
      expect(cubit.state.enabled, isTrue);
      expect(phone.waiting, isNotEmpty);
    });

    test('switched off in phone settings shows as off', () async {
      open();
      await cubit.onVisible();
      await cubit.turnOn(via: 'settings');
      phone.permission = false;
      await cubit.onVisible();
      expect(cubit.state.enabled, isFalse);
    });

    test('under-13s never get reminders', () async {
      ComplianceCubit(store).submitBirthYear(2018, currentYear: 2026);
      await pumpEventQueue();
      open();
      await cubit.onVisible();
      expect(cubit.state.available, isFalse);
      expect(await cubit.turnOn(via: 'settings'), isFalse);
      expect(phone.calls, 0);
    });

    test('an unseen start (Android showing a reminder) touches nothing', () async {
      open();
      daily.refresh();
      await cubit.sync();
      expect(phone.calls, 0);
    });
  });

  group('app', () {
    Future<void> boot(WidgetTester t) async {
      t.view.physicalSize = const Size(412 * 3, 915 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      TutorialCubit(store).markSeen('starter_popup');
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(
        SnakesSlitherApp(
          store: store,
          levels: testLevels(),
          ads: FakeAdsService(),
          audio: AudioService(enabled: false),
          clock: clock,
          reminders: phone,
        ),
      );
      await t.pumpAndSettle();
    }

    GoRouter router(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first));

    testWidgets('asks once after a Daily win; yes schedules them', (t) async {
      await boot(t);
      router(t).go('/daily');
      await t.pumpAndSettle();
      expect(find.byKey(AppKeys.reminderPopup), findsNothing);
      t.element(find.byKey(AppKeys.dailyScreen)).read<DailyCubit>().completeDaily();
      await t.pumpAndSettle();
      expect(find.byKey(AppKeys.reminderPopup), findsOneWidget);
      await t.tap(find.byKey(AppKeys.reminderYes));
      await t.pumpAndSettle();
      expect(find.byKey(AppKeys.reminderPopup), findsNothing);
      expect(phone.waiting.first.title, 'Keep your Jungle Streak!');
      expect(phone.waiting.first.body, contains('Day 2 reward: 75 coins'));

      router(t).go('/settings');
      await t.pumpAndSettle();
      expect(find.byKey(AppKeys.settingsReminders), findsOneWidget);
    });

    testWidgets('a reminder that opened the app leads to the Daily, once', (t) async {
      phone.launch = 'streakEnding|2026-11-02';
      await boot(t);
      expect(find.byKey(AppKeys.dailyScreen), findsOneWidget);
      router(t).go('/');
      await t.pumpAndSettle();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.byKey(AppKeys.homeScreen), findsOneWidget);
    });

    testWidgets('a tapped reminder never throws away a board in play', (t) async {
      await boot(t);
      router(t).go('/play/3');
      await t.pump(const Duration(seconds: 1));
      phone.tap!('dailyReady|2026-11-02');
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.gameplayScreen), findsOneWidget);
    });
  });
}
