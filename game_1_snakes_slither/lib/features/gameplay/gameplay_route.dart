import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'package:intl/intl.dart' show DateFormat;

import '../../contracts/view_models.dart';
import '../../data/level_repository.dart';
import '../../data/save_store.dart';
import '../../services/ads_service.dart';
import '../../services/analytics.dart';
import '../../services/audio_service.dart';
import '../../services/perf/perf.dart';
import '../../services/time_guard.dart';
import '../../state/ads_cubit.dart';
import '../../state/daily_cubit.dart';
import '../../state/economy.dart';
import '../../state/progress_cubit.dart';
import '../../state/review_cubit.dart';
import '../../state/settings_cubit.dart';
import '../../state/streak_cubit.dart';
import '../../state/wallet_cubit.dart';
import '../../ui/popups/popups.dart';
import '../../ui/popups/review_popup.dart';
import '../../ui/screens/gameplay_screen.dart';
import '../../ui/theme/tokens.dart';
import '../../state/tutorial_cubit.dart';
import '../../ui/popups/tutorial_popups.dart';
import 'board_input.dart';
import 'game_bloc.dart';
import 'play_tracker.dart';
import 'tutorials.dart';
import '../l10n_logic.dart';
import '../meta/daily_route.dart';

/// Loads a level and connects GameBloc to the gameplay screen and popups.
class GameplayRoute extends StatelessWidget {
  const GameplayRoute({super.key, required this.levelNumber, this.customLevel, this.isDaily = false});

  final int levelNumber;
  final Level? customLevel;
  final bool isDaily;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<LevelRepository>();
    final progress = context.read<ProgressCubit>();
    // Never skip or auto-clear a broken level; offer a way out instead.
    Widget unavailable() => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.levelUnavailable),
            TextButton(onPressed: () => context.go('/'), child: Text(context.l10n.home)),
          ],
        ),
      ),
    );
    final Level level;
    if (customLevel != null) {
      level = customLevel!;
    } else {
      // A link can't skip ahead to a level the map hasn't opened yet.
      if (!progress.state.isUnlocked(levelNumber)) return unavailable();
      try {
        level = repo.load(levelNumber);
      } catch (_) {
        return unavailable();
      }
    }
    final daily = isDaily ? context.read<DailyCubit>() : null;
    final dailyState = daily?.state;
    return BlocProvider(
      key: ValueKey(isDaily ? 'daily' : levelNumber),
      create: (c) => GameBloc(
        level: level,
        wallet: c.read<WalletCubit>(),
        progress: progress,
        ads: c.read<AdsCubit>(),
        hasNextLevel: isDaily ? false : repo.exists(levelNumber + 1),
        guidedTaps: !isDaily && Tutorials.guidedTaps(level.number, c.read<TutorialCubit>().state),
        tracker: _trackerFor(c, level, isDaily: isDaily),
        // The Daily pays through the Daily and streak, never as a level.
        savesProgress: !isDaily,
        daily: daily,
        startHearts: dailyState?.initialHearts ?? AttemptRules.startHearts,
        boosterLevel: isDaily ? progress.state.nextLevel : null,
        parMovesForThreeStars: dailyState?.modifier == DailyModifier.parMoves,
      ),
      child: _GameplayView(isDaily: isDaily, introType: isDaily ? null : repo.introducesMechanic(level.number)),
    );
  }
}

/// "20 Dec" in the player's language; English if that language's date
/// names aren't loaded.
String _shortDate(DateTime d, String locale) {
  try {
    return DateFormat('d MMM', locale).format(d);
  } catch (_) {
    return DateFormat('d MMM', 'en').format(d);
  }
}

/// Analytics for this board; the Daily is tracked apart from numbered levels.
PlayTracker _trackerFor(BuildContext c, Level level, {required bool isDaily}) {
  final analytics = c.read<Analytics>();
  if (!isDaily) return PlayTracker.level(analytics, level);
  final d = c.read<DailyCubit>().state;
  return PlayTracker.daily(analytics, level, dayKey: d.dayKey, modifier: d.modifier.name);
}

class _GameplayView extends StatefulWidget {
  const _GameplayView({this.isDaily = false, this.introType});
  final bool isDaily;

  /// Mechanic this level introduces (its "NEW!" card shows first).
  final String? introType;

  @override
  State<_GameplayView> createState() => _GameplayViewState();
}

class _GameplayViewState extends State<_GameplayView> {
  late final AppLifecycleListener _life = AppLifecycleListener(
    onHide: () => context.read<GameBloc>().add(const Paused()),
  );

  final _frames = FrameMonitor();

  @override
  void initState() {
    super.initState();
    _life; // start listening
    _frames.start();
  }

  @override
  void dispose() {
    _life.dispose();
    _frames.stop();
    super.dispose();
  }

  bool _showGift = false;
  bool _winRecorded = false;

  /// What today's Daily paid when it was won (shown on its result card).
  DailyPayout? _dailyPayout;

  WinContext _winContext(LevelCompleteData r) => WinContext(
    level: r.level,
    hasGiftBasket: r.gift != null && !r.gift!.isChest,
    hasChest: r.gift?.isChest ?? false,
    hasRush: r.rushNext,
  );

  /// Win sequence: Gift Basket / Chest ⇒ Golden Slither Rush (no ads around
  /// it) ⇒ next level, or after L500 the Phase Complete screen.
  Future<void> _afterRewards(BuildContext context, LevelCompleteData r) async {
    final router = GoRouter.of(context);
    final ads = context.read<AdsCubit>();
    // The review question takes this break's place: no ad right after it.
    final asked = await _maybeAskReview(context, r.level);
    if (!mounted) return;
    if (r.rushNext) {
      router.go('/rush/${r.level}');
      return;
    }
    if (!asked) await ads.maybeShowInterstitial(_winContext(r));
    if (!mounted) return;
    router.go(r.hasNext ? '/play/${r.level + 1}' : '/map');
  }

  /// Asks for a game review when it is due (after 5 levels, then every 10
  /// more until one is sent). True when the popup was shown.
  Future<bool> _maybeAskReview(BuildContext context, int level) async {
    final review = context.read<ReviewCubit>();
    if (!review.due) return false;
    review.shown();
    final locale = Localizations.localeOf(context).toLanguageTag();
    var sent = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => ReviewPopup(
        maxCommentLength: ReviewCubit.maxCommentLength,
        onSubmit: (rating, comment) {
          sent = true;
          review.submit(rating: rating, comment: comment, level: level, locale: locale);
        },
        onNotNow: () => Navigator.of(dialogCtx).pop(),
        onDone: () => Navigator.of(dialogCtx).pop(),
      ),
    );
    // Closed with Not now or the back button: ask again later.
    if (!sent) review.dismissed();
    return true;
  }

  bool _richBackdrop(BuildContext context) =>
      context.read<PerfSettings>().profile(batterySaver: context.read<SettingsCubit>().state.batterySaver).tier ==
      DeviceTier.high;

  int _lastCueSeq = 0;
  GameStatus? _lastStatus;

  /// Sound, haptics and toasts for what just happened. Runs once per cue.
  void _onCue(BuildContext context, GameState s) {
    final audio = context.read<AudioService>();
    if (s.status != _lastStatus) {
      _lastStatus = s.status;
      if (s.status == GameStatus.won) audio.play(Sfx.winStinger);
      if (s.status == GameStatus.failed) audio.play(Sfx.fail);
    }
    if (s.cueSeq == _lastCueSeq) return;
    _lastCueSeq = s.cueSeq;
    if (s.cue != null) {
      try {
        audio.playCue(s.cue!);
      } catch (_) {}
    }
    final msg = switch (s.cue) {
      GameCue.hintNoSolution => context.l10n.hintNoSolution,
      GameCue.notEnoughCoins => context.l10n.notEnoughCoins,
      _ => null,
    };
    if (msg != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _restart(BuildContext context, GameState s) async {
    final bloc = context.read<GameBloc>();
    if (s.attempt.moves > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(context.l10n.restartConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.l10n.restart)),
          ],
        ),
      );
      if (ok != true) return;
    }
    _restartNow(bloc);
  }

  void _restartNow(GameBloc bloc) {
    _winRecorded = false;
    _showGift = false;
    _frames.start();
    bloc.add(const Restarted());
  }

  /// Back on a finished board leaves it, like the popup's map/home button.
  void _leaveFinished(BuildContext context, GameStatus s) {
    if (widget.isDaily) return context.go('/daily');
    final r = context.read<GameBloc>().state.result;
    if (s == GameStatus.won && r != null) {
      _leaveWon(context, r, '/map');
      return;
    }
    context.go(s == GameStatus.won ? '/map' : '/');
  }

  /// Leaves a won map level for [to] with the same review and interstitial
  /// rules as Next, so replays get ads exactly like first clears.
  Future<void> _leaveWon(BuildContext context, LevelCompleteData r, String to) async {
    final router = GoRouter.of(context);
    final ads = context.read<AdsCubit>();
    final asked = await _maybeAskReview(context, r.level);
    if (!mounted) return;
    if (!asked) await ads.maybeShowInterstitial(_winContext(r));
    if (mounted) router.go(to);
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GameBloc>();
    final tutorial = context.watch<TutorialCubit>().state;
    final wallet = context.watch<WalletCubit>().state;
    final settings = context.watch<SettingsCubit>().state;
    final progress = context.watch<ProgressCubit>().state;
    final ads = context.read<AdsCubit>();
    // An ad that finishes loading wakes the "Watch ad" buttons up.
    context.select((AdsCubit c) => c.state.rewardedReady);

    return BlocConsumer<GameBloc, GameState>(
      listenWhen: (a, b) => a.cueSeq != b.cueSeq || a.status != b.status,
      listener: (context, s) {
        final tc = context.read<TutorialCubit>();
        if (!widget.isDaily) Tutorials.doneBy(s).forEach(tc.markSeen);
        if (s.status == GameStatus.won || s.status == GameStatus.failed) {
          final perf = context.read<PerfSettings>();
          final r = _frames.stop();
          perf.levelFinished(r);
          context.read<GameBloc>().tracker?.perf(frames: r.frames, jankRatio: r.jankRatio, p95RasterUs: r.p95RasterUs);
        }
        if (s.status == GameStatus.won && s.result != null && !_winRecorded) {
          _winRecorded = true;
          // Every win refreshes the backup copy of the save.
          context.read<SaveStore>().backup();
          if (widget.isDaily) {
            _dailyPayout = context.read<DailyCubit>().completeDaily(day: context.read<GameBloc>().dailyDay);
          } else {
            context.read<AdsCubit>().recordWin(_winContext(s.result!));
            context.read<ReviewCubit>().recordLevelPlayed();
          }
        }
        _onCue(context, s);
      },
      builder: (context, s) {
        final lv = s.level.number;
        final a = s.attempt;
        final popup = _popup(context, s, wallet, settings, progress, ads);
        final playing = s.status == GameStatus.playing || s.status == GameStatus.animating;
        final tip = widget.isDaily || popup != null || !playing ? null : Tutorials.tipFor(s, tutorial);
        final intro = widget.isDaily ? null : Tutorials.introFor(lv, widget.introType, tutorial);
        final focus = tip?.focus ?? TipFocus.none;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (s.miniShopFor != null) {
              _dismissMiniShop(bloc, wallet);
            } else if (s.status == GameStatus.secondChance) {
              bloc.add(const ReviveDeclined());
            } else if (s.status == GameStatus.won ||
                s.status == GameStatus.failed ||
                s.status == GameStatus.stuck) {
              _leaveFinished(context, s.status);
            } else if (s.status == GameStatus.paused) {
              bloc.add(const Resumed());
            } else {
              bloc.add(const Paused());
            }
          },
          child: Stack(
            children: [
              GameplayScreen(
                previewBlocked: s.preview != null && !s.preview!.lane.isClear,
                hud: HudData(
                  level: lv,
                  isHard: s.level.tag == LevelTag.hard,
                  hearts: a.hearts,
                  maxHearts: AttemptRules.maxHearts,
                  shieldCharges: a.shieldCharges,
                  moves: a.moves,
                  coins: wallet.coins,
                  gemsLeft: s.level.mechanicTypes.contains('M026') ? a.board.gemsLeft : null,
                  mongooseHp: a.board.mongooseHp ?? (s.level.mechanicTypes.contains('M049') ? 0 : null),
                  showHearts: lv != 1,
                  highlightHearts: focus == TipFocus.hearts,
                  highlightMoves: focus == TipFocus.moves,
                ),
                boosters: [
                  for (final b in Booster.values)
                    BoosterButtonData(
                      booster: b,
                      count: wallet.count(b),
                      locked: !Economy.isUnlocked(b, bloc.boosterLevel),
                      unlockLevel: Economy.unlockLevel[b]!,
                      used: a.usesOf(b),
                      cap: AttemptRules.boosterCap[b]!,
                      enabled: s.acceptsBoosters && !a.capReached(b) && !(b == Booster.shield && a.shieldActive),
                      active:
                          (b == Booster.shield && a.shieldActive) ||
                          (b == Booster.hammer && s.status == GameStatus.hammerTarget),
                      highlight: switch (b) {
                        Booster.hint => focus == TipFocus.hint,
                        Booster.shield => focus == TipFocus.shield,
                        Booster.hammer => focus == TipFocus.hammer,
                      },
                    ),
                ],
                board: const BoardInput(),
                hammerMode: s.status == GameStatus.hammerTarget,
                onPause: () => bloc.add(const Paused()),
                onBooster: (b) => bloc.add(BoosterPressed(b)),
                onCancelHammer: () => bloc.add(const HammerCancelled()),
                banner: !widget.isDaily && ads.bannerFor(lv) ? ads.service.banner() : null,
                bannerHeight: !widget.isDaily && ads.bannerFor(lv)
                    ? bannerReserveFor(MediaQuery.sizeOf(context).width)
                    : 0,
              ),
              if (tip != null)
                TutorialTip(data: tip.data, onGotIt: () => context.read<TutorialCubit>().markSeen(tip.data.id)),
              if (intro != null && popup == null) ...[
                const ModalBarrier(color: AppColors.scrim, dismissible: false),
                MechanicIntroCard(data: intro, onGotIt: () => context.read<TutorialCubit>().markSeen(intro.type)),
              ],
              if (popup != null) ...[
                // A full-screen blur is redone every frame the popup animates, so
                // only High tier phones (not on Battery Saver) get it.
                if (_richBackdrop(context))
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                    child: const ModalBarrier(color: AppColors.scrim, dismissible: false),
                  )
                else
                  const ModalBarrier(color: AppColors.scrim, dismissible: false),
                popup,
              ],
            ],
          ),
        );
      },
    );
  }

  /// The close button and the phone's Back button do the same.
  void _dismissMiniShop(GameBloc bloc, WalletState wallet) {
    final shop = bloc.state.miniShopFor;
    if (shop == null) return;
    bloc.miniShopChoice('dismiss', canAfford: wallet.coins >= Economy.singlePrice[shop]!);
    bloc.closeMiniShop();
  }

  Widget? _popup(
    BuildContext context,
    GameState s,
    WalletState wallet,
    SettingsData settings,
    ProgressState progress,
    AdsCubit ads,
  ) {
    final bloc = context.read<GameBloc>();
    final lv = s.level.number;
    final shop = s.miniShopFor;
    if (shop != null) {
      void buy({required bool pack}) {
        final ok = context.read<WalletCubit>().buyBooster(shop, pack: pack);
        bloc.miniShopChoice(pack ? 'pack' : 'single', canAfford: ok);
        if (!ok) return;
        bloc.closeMiniShop();
        // The player asked for this booster: use it now, no second tap.
        bloc.add(BoosterPressed(shop));
      }

      return MiniShopSheet(
        data: MiniShopData(
          booster: shop,
          singlePrice: Economy.singlePrice[shop]!,
          packPrice: Economy.packPrice[shop]!,
          coins: wallet.coins,
        ),
        onBuySingle: () => buy(pack: false),
        onBuyPack: () => buy(pack: true),
        onClose: () => _dismissMiniShop(bloc, wallet),
      );
    }
    switch (s.status) {
      case GameStatus.paused:
        return PausePopup(
          settings: settings,
          onResume: () => bloc.add(const Resumed()),
          onRestart: () => _restart(context, s),
          onMap: () => context.go(widget.isDaily ? '/daily' : '/map'),
          onHome: () => context.go('/'),
          onToggle: context.read<SettingsCubit>().toggle,
          level: widget.isDaily ? null : lv,
          moves: s.attempt.moves,
        );
      case GameStatus.secondChance:
        return SecondChancePopup(
          key: ValueKey('sc-${s.attempt.adRevives}-${s.attempt.refills}'),
          data: SecondChanceData(
            adAvailable: ads.rewardedReady,
            adUsedForLevel: bloc.adReviveUsed,
            refillsLeft: s.attempt.refillsLeft,
            refillCost: AttemptRules.refillCost,
            coins: wallet.coins,
          ),
          paused: s.adBusy,
          onWatchAd: () => bloc.add(const ReviveWithAd()),
          onRefill: () => bloc.add(const ReviveWithCoins()),
          onDecline: () => bloc.add(const ReviveDeclined()),
        );
      case GameStatus.stuck:
        return StuckSheet(
          onRestart: () => _restartNow(bloc),
          onHome: () => context.go(widget.isDaily ? '/daily' : '/'),
        );
      case GameStatus.failed:
        return LevelFailedPopup(
          level: widget.isDaily ? null : lv,
          moves: s.attempt.moves,
          tip: context.l10n.failTips[(lv + s.attempt.moves) % context.l10n.failTips.length],
          onRetry: () => _restartNow(bloc),
          onHome: () => context.go(widget.isDaily ? '/daily' : '/'),
        );
      case GameStatus.won:
        if (widget.isDaily) {
          final time = context.read<TimeGuard>();
          final now = time.now();
          final dayKey = bloc.dailyDay!;
          // Won after midnight: the next Daily is already open.
          final late = dayKey != time.dayKey();
          final streakState = context.read<StreakCubit>().state;
          final day = DateTime.tryParse(dayKey) ?? now;
          final stamped = _shortDate(day, Localizations.localeOf(context).toLanguageTag());
          final r = s.result!;
          final (h, m) = DailyRoute.untilMidnight(now);

          // The streak has already moved on to tomorrow when this shows, so
          // the day just cleared comes from what the win paid.
          final paid = _dailyPayout;
          final cleared = paid?.streak;
          final nextDay = streakState.currentDay;
          final nextReward = StreakState.ladder[(nextDay - 1).clamp(0, 6)];
          final nextBooster = nextReward.booster != null
              ? context.l10n.plusOneBooster(context.l10n.boosterName(nextReward.booster!))
              : '';
          final tomorrowRewardText = context.l10n.tomorrowReward(nextBooster, nextReward.coins, nextDay);

          return DailyResultPopup(
            data: DailyResultData(
              dayTitle: DailyRoute.dayTitle(day, bloc.dailyModifier!, context.l10n),
              stampedDate: stamped,
              stars: r.stars,
              moves: s.attempt.moves,
              parMoves: s.level.parMoves,
              clearCoins: paid?.clearCoins ?? 0,
              streakDay: cleared?.day ?? streakState.currentDay,
              streakCoins: cleared?.coins ?? 0,
              tomorrowRewardText: late ? '' : tomorrowRewardText,
              nextDailyTimeLeft: late ? '' : context.l10n.hoursMinutes(h, m),
            ),
            onCollect: () => context.go('/daily'),
          );
        }
        final r = s.result!;
        if (_showGift && r.gift != null) {
          return GiftBasketPopup(data: r.gift!, onCollect: () => _afterRewards(context, r));
        }
        return LevelCompletePopup(
          data: r,
          adBusy: s.adBusy,
          adAvailable: ads.rewardedReady,
          onDouble: () => bloc.add(const DoubleCoinsRequested()),
          // Win sequence: Gift Basket (if any) ⇒ interstitial check ⇒ next level.
          onNext: () => r.gift != null ? setState(() => _showGift = true) : _afterRewards(context, r),
          // Leaving to the map (the usual way out of a replay) runs the same
          // review and ad checks as Next.
          onMap: () => _leaveWon(context, r, '/map'),
        );
      default:
        return null;
    }
  }
}
