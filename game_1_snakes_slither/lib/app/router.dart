import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../contracts/app_info.dart';
import '../contracts/view_models.dart';
import '../data/daily_level_factory.dart';
import '../data/level_repository.dart';
import '../features/gameplay/gameplay_route.dart';
import '../features/l10n_logic.dart';
import '../features/meta/daily_route.dart';
import '../features/meta/reminders.dart';
import '../features/meta/shop_route.dart';
import '../features/meta/wheel_route.dart';
import '../features/rush/rush_route.dart';
import '../logging/app_logger.dart';
import '../services/games_service.dart';
import '../services/leaderboard_service.dart';
import '../state/account_cubit.dart';
import '../state/compliance_cubit.dart';
import '../ui/screens/age_gate_screen.dart';
import '../services/firebase_services.dart';
import '../services/ads_service.dart';
import '../services/time_guard.dart';
import '../state/economy.dart';
import '../state/ads_cubit.dart';
import '../state/daily_cubit.dart';
import '../state/iap_cubit.dart';
import '../state/leaderboard_cubit.dart';
import '../state/progress_cubit.dart';
import '../state/reminder_cubit.dart';
import '../state/settings_cubit.dart';
import '../state/streak_cubit.dart';
import '../state/tutorial_cubit.dart';
import '../state/wallet_cubit.dart';
import '../state/wheel_cubit.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/leaderboards_screen.dart';
import '../ui/screens/level_map_screen.dart';
import '../ui/screens/phase_complete_screen.dart';
import '../ui/screens/settings_screen.dart';
import '../ui/screens/vip_screen.dart';
import '../ui/theme/tokens.dart';
import '../services/store_link.dart';
import '../state/update_cubit.dart';
import '../ui/popups/update_popup.dart';

GoRouter buildRouter() => GoRouter(
  // First launch answers the neutral age question before anything else.
  redirect: (c, st) {
    final done = c.read<ComplianceCubit>().state.ageGateDone;
    if (!done && st.matchedLocation != '/age') return '/age';
    if (done && st.matchedLocation == '/age') return '/';
    return null;
  },
  routes: [
    GoRoute(
      path: '/age',
      builder: (c, _) => AgeGateScreen(
        currentYear: c.read<TimeGuard>().clock.now().year,
        onSubmit: (y) {
          c.read<ComplianceCubit>().submitBirthYear(y, currentYear: c.read<TimeGuard>().clock.now().year);
          c.go('/');
        },
      ),
    ),
    GoRoute(path: '/', builder: (c, _) => const _HomeRoute()),
    GoRoute(path: '/map', builder: (c, _) => const _BackTo('/', child: _MapRoute())),
    GoRoute(path: '/settings', builder: (c, _) => const _BackTo('/', child: _SettingsRoute())),
    GoRoute(path: '/shop', builder: (c, _) => const _BackTo('/', child: ShopRoute())),
    GoRoute(path: '/vip', builder: (c, _) => const _BackTo('/shop', child: VipRoute())),
    GoRoute(path: '/ranks', builder: (c, _) => const _BackTo('/', child: _RanksRoute())),
    GoRoute(path: '/wheel', builder: (c, _) => const _BackTo('/', child: WheelRoute())),
    GoRoute(path: '/daily', builder: (c, _) => const _BackTo('/', child: DailyRoute())),
    GoRoute(
      path: '/rush/:n',
      builder: (c, st) => RushRoute(afterLevel: int.tryParse(st.pathParameters['n']!) ?? 25),
    ),
    GoRoute(path: '/phase-complete', builder: (c, _) => const _BackTo('/', child: _PhaseCompleteRoute())),
    GoRoute(
      path: '/daily/play',
      // Only today's open Daily: not before L15, not twice, not on a
      // clock that was moved back.
      redirect: (c, _) {
        final s = c.read<DailyCubit>().state;
        return (!s.unlocked || s.completed || s.timeLocked) ? '/daily' : null;
      },
      builder: (c, _) {
        final daily = c.read<DailyCubit>();
        final time = c.read<TimeGuard>();
        final date = time.now();
        final level = DailyLevelFactory.buildDailyLevel(
          dayKey: daily.state.dayKey,
          date: date,
          modifier: daily.state.modifier,
          highestCleared: daily.state.ruleLevel,
          levels: c.read<LevelRepository>(),
        );
        return GameplayRoute(levelNumber: 0, customLevel: level, isDaily: true);
      },
    ),
    GoRoute(
      path: '/play/:n',
      builder: (c, st) => GameplayRoute(levelNumber: int.tryParse(st.pathParameters['n']!) ?? 0),
    ),
  ],
);

/// These screens take Home's place instead of opening on top of it, so without
/// this the phone's Back button would close the game.
class _BackTo extends StatelessWidget {
  const _BackTo(this.to, {required this.child});
  final String to;
  final Widget child;
  @override
  Widget build(BuildContext context) => PopScope(
    // Opened on top of another screen: Back returns there as usual.
    canPop: context.canPop(),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(to);
    },
    child: child,
  );
}

class _HomeRoute extends StatelessWidget {
  const _HomeRoute();
  @override
  Widget build(BuildContext context) {
    final coins = context.watch<WalletCubit>().state.coins;
    final progress = context.watch<ProgressCubit>().state;
    final repo = context.read<LevelRepository>();
    final next = progress.nextLevel;
    context.watch<WheelCubit>(); // rebuild on spins
    final wheel = context.read<WheelCubit>();
    final ads = context.watch<AdsCubit>();
    final daily = context.watch<DailyCubit>().state;
    final streak = context.watch<StreakCubit>().state;
    final iap = context.watch<IapCubit>();
    final tutorial = context.watch<TutorialCubit>();
    final starter = tutorial.state.has('starter_popup') ? null : starterOffer(iap);

    final home = HomeScreen(
      data: HomeData(
        coins: coins,
        // The Rush after the last level and the Phase Complete screen are
        // still opened from here.
        nextLevel: progress.pendingRush ?? (progress.phaseCompletePending ? progress.highestCleared : next),
        allCleared: progress.pendingRush == null && !progress.phaseCompletePending && !repo.exists(next),
        wheelUnlocked: wheel.unlocked,
        freeSpinReady: wheel.freeAvailable,
        vipActive: ads.vipActive,
        dailyUnlocked: daily.unlocked,
        dailyTitle: daily.dayKey,
        dailyModifier: context.l10n.modifierName(daily.modifier),
        dailyStreak: streak.totalStreakDays,
        dailyCompleted: daily.completed,
      ),
      // An earned Golden Slither Rush that was interrupted comes first.
      onPlay: () => context.go(
        progress.pendingRush != null
            ? '/rush/${progress.pendingRush}'
            : progress.phaseCompletePending
            ? '/phase-complete'
            : '/play/$next',
      ),
      onOpenMap: () => context.go('/map'),
      onOpenSettings: () => context.go('/settings'),
      onOpenShop: () => context.go('/shop'),
      onOpenWheel: () => context.go('/wheel'),
      onOpenDaily: () => context.go('/daily'),
      onOpenLeaderboards: () => context.go('/ranks'),
      banner: ads.bannerFor(next) ? ads.service.banner() : null,
      bannerHeight: ads.bannerFor(next) ? bannerReserveFor(MediaQuery.sizeOf(context).width) : 0,
    );
    final update = context.watch<UpdateCubit>();
    if (update.state.show) {
      // A newer build comes before any offer; a forced one cannot be closed.
      update.shown();
      return PopScope(
        canPop: !update.state.forced,
        child: Stack(
          children: [
            home,
            const ModalBarrier(color: AppColors.scrim, dismissible: false),
            UpdatePopup(
              forced: update.state.forced,
              onUpdate: () {
                update.updateTapped();
                StoreLink.openListing();
              },
              onLater: update.later,
            ),
          ],
        ),
      );
    }
    if (starter == null) return home;
    // Shown once after L15; the offer stays in Shop › Offers until it ends.
    return Stack(
      children: [
        home,
        const ModalBarrier(color: AppColors.scrim, dismissible: false),
        StarterPackPopup(
          data: starter,
          onBuy: () {
            tutorial.markSeen('starter_popup');
            iap.buy(starter.productId, source: 'starter_popup');
          },
          onClose: () => tutorial.markSeen('starter_popup'),
        ),
      ],
    );
  }
}

class _MapRoute extends StatelessWidget {
  const _MapRoute();
  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressCubit>().state;
    final ads = context.watch<AdsCubit>();
    final repo = context.read<LevelRepository>();
    var next = 1;
    while (next < repo.count && p.isCleared(next)) {
      next++;
    }
    return LevelMapScreen(
      currentReward: Economy.clearCoins(repo.tagOf(next)),
      nodes: [
        for (var n = 1; n <= repo.count; n++)
          LevelNodeData(
            number: n,
            state: !p.isUnlocked(n)
                ? NodeState.locked
                : p.isCleared(n)
                ? NodeState.cleared
                : NodeState.current,
            stars: p.starsFor(n),
            isHard: repo.tagOf(n).name == 'hard',
            isIntro: repo.introducesMechanic(n) != null,
            parMoves: repo.parMovesOf(n),
            difficulty: repo.difficultyOf(n),
            mechanics: repo.mechanicsOf(n),
          ),
      ],
      onLevelTap: (n) {
        if (p.isUnlocked(n)) context.go('/play/$n');
      },
      onBack: () => context.go('/'),
      banner: ads.bannerFor(next) ? ads.service.banner() : null,
      bannerHeight: ads.bannerFor(next) ? bannerReserveFor(MediaQuery.sizeOf(context).width) : 0,
    );
  }
}

/// Home settings: same list as Pause, without Resume/Restart.
class _SettingsRoute extends StatelessWidget {
  const _SettingsRoute();
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>();
    final account = context.watch<AccountCubit>();
    final a = account.state;
    final reminders = context.watch<ReminderCubit>();
    final r = reminders.state;
    return SettingsScreen(
      settings: settings.state,
      onToggle: settings.toggle,
      onBack: () => context.go('/'),
      onPrivacyChoices: () => context.read<AdsCubit>().service.showPrivacyOptions(),
      onRestorePurchases: () => context.read<IapCubit>().restore(),
      onReportProblem: () => reportProblem(context),
      cloudSave: a.available ? CloudSaveData(linked: a.linked, busy: a.busy, failed: a.linkFailed) : null,
      onCloudSave: () => a.linked ? account.backup(force: true) : account.link(),
      reminders: r.available ? r.enabled : null,
      onReminders: () => r.enabled ? reminders.turnOff(via: 'settings') : turnOnReminders(context, via: 'settings'),
    );
  }
}

/// Copies a short report for support. The log is added only when the
/// player turned on "Share diagnostics".
/// Short ID support can search for, e.g. BR-7F3K2Q (no 0/O/1/I).
String newReportId([math.Random? random]) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = random ?? math.Random.secure();
  return 'BR-${List.generate(6, (_) => chars[r.nextInt(chars.length)]).join()}';
}

Future<void> reportProblem(BuildContext context) async {
  final l = context.l10n;
  final settings = context.read<SettingsCubit>().state;
  final progress = context.read<ProgressCubit>().state;
  final reportId = newReportId();
  final b = StringBuffer()
    ..writeln(l.problemReportTitle)
    ..writeln(l.problemReportId(reportId))
    ..writeln(l.problemReportVersion(appVersion))
    ..writeln(l.problemReportPlatform(defaultTargetPlatform.name))
    ..writeln(l.problemReportHighestLevel(progress.highestCleared));
  if (settings.shareDiagnostics) {
    b.writeln('--- recent log ---');
    for (final e in AppLogger.instance.getRecentLogs(80)) {
      b.writeln(e);
    }
  }
  await Clipboard.setData(ClipboardData(text: b.toString()));
  AppLogger.instance.info('support', 'I-REPORT', 'problem report', {'reportId': reportId});
  final sent = settings.shareDiagnostics && await FirebaseServices.sendReport(reportId, b.toString());
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        sent
            ? context.l10n.reportSent(reportId)
            : settings.shareDiagnostics
            ? context.l10n.reportCopiedStore(reportId)
            : context.l10n.reportCopiedNoLog(reportId),
      ),
    ),
  );
}

class _PhaseCompleteRoute extends StatelessWidget {
  const _PhaseCompleteRoute();
  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressCubit>();
    final p = progress.state;
    if (p.phaseCompletePending) {
      WidgetsBinding.instance.addPostFrameCallback((_) => progress.phaseCompleteShown());
    }
    final repo = context.read<LevelRepository>();
    var stars = 0;
    for (var n = 1; n <= repo.count; n++) {
      stars += p.starsFor(n);
    }
    return PhaseCompleteScreen(
      stars: stars,
      maxStars: repo.count * 3,
      onReplay: () => context.go('/map'),
      onHome: () => context.go('/'),
    );
  }
}

class _RanksRoute extends StatelessWidget {
  const _RanksRoute();
  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressCubit>().state;
    final streak = context.watch<StreakCubit>().state;
    final games = context.read<GamesService>();
    final highest = p.highestCleared;
    final stars = p.totalStars();
    final streakDays = streak.totalStreakDays;
    return BlocProvider(
      create: (_) => LeaderboardCubit(
        highestLevel: highest,
        totalStars: stars,
        streakDays: streakDays,
        // Without online Ranks only the player's own numbers show.
        allowed: context.read<ComplianceCubit>().state.onlineRanksAllowed,
      )..load(),
      child: BlocBuilder<LeaderboardCubit, LeaderboardState>(
        builder: (context, s) {
          final cubit = context.read<LeaderboardCubit>();
          return LeaderboardsScreen(
            highestLevel: highest,
            totalStars: stars,
            streakDays: streakDays,
            online: games.available,
            currentUid: LeaderboardService.currentUid,
            entries: s.entries,
            currentUserRank: s.userRank,
            loading: s.loading,
            failed: s.failed,
            onTabChanged: cubit.selectTab,
            onRetry: cubit.isSupported ? cubit.load : null,
            onOpenBoard: (i) => games.show(Board.values[i]),
            onBack: () => context.go('/'),
          );
        },
      ),
    );
  }
}
