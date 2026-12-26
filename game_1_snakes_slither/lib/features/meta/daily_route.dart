import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../contracts/view_models.dart';
import '../../services/time_guard.dart';
import '../../state/ads_cubit.dart';
import '../../state/daily_cubit.dart';
import '../../state/economy.dart';
import '../../state/reminder_cubit.dart';
import '../../state/streak_cubit.dart';
import '../../state/wallet_cubit.dart';
import '../../ui/popups/popups.dart';
import '../../ui/popups/reminder_popup.dart';
import '../../ui/screens/daily_screen.dart';
import '../../ui/theme/tokens.dart';
import '../l10n_logic.dart';
import 'reminders.dart';

class DailyRoute extends StatelessWidget {
  const DailyRoute({super.key});

  static String dayTitle(DateTime date, DailyModifier modifier, AppLocalizations l) =>
      '${l.weekdayName(date.weekday)} · ${l.modifierName(modifier)}';

  /// Hours and minutes until local midnight, when the next Daily starts.
  static (int, int) untilMidnight(DateTime now) {
    final diff = DateTime(now.year, now.month, now.day + 1).difference(now);
    return (diff.inHours, diff.inMinutes % 60);
  }

  void _showSaverDialog(
    BuildContext context,
    StreakCubit streak,
    WalletCubit wallet,
    AdsCubit ads,
  ) {
    final s = streak.state;
    final nextReward = StreakState.ladder[(s.currentDay - 1).clamp(0, 6)];
    final boosterText = nextReward.booster != null
        ? context.l10n.plusOneBooster(context.l10n.boosterName(nextReward.booster!))
        : '';

    ads.offered('streak_saver');
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => BlocBuilder<AdsCubit, AdsState>(
        bloc: ads,
        builder: (dialogCtx, _) => StreakSaverDialog(
          data: StreakSaverData(
            currentStreakDays: s.totalStreakDays,
            nextDayNumber: s.currentDay,
            nextDayCoins: nextReward.coins,
            nextDayBoosterText: boosterText,
            canAffordCoins: wallet.state.coins >= Economy.streakSaverCoins,
            adAvailable: ads.rewardedReady,
          ),
          onWatchAd: () async {
            final ok = await streak.saveStreakWithAd();
            if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.adFailed)),
              );
            }
          },
          onSaveWithCoins: () {
            final ok = streak.saveStreakWithCoins();
            if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.notEnoughCoins)),
              );
            }
          },
          onDecline: () {
            streak.declineSaver();
            if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daily = context.watch<DailyCubit>();
    final streak = context.watch<StreakCubit>();
    final wallet = context.watch<WalletCubit>();
    final ads = context.read<AdsCubit>();
    final time = context.read<TimeGuard>();
    final now = time.now();

    final sState = streak.state;
    final dState = daily.state;

    final saverOffer = sState.hasSaverOffer;
    final saverUsed = sState.cycleSaverUsed;
    final saverStatus = saverOffer
        ? context.l10n.saverOfferTap
        : saverUsed
            ? context.l10n.saverUsedCycle
            : context.l10n.saverAvailable;
    final (h, m) = untilMidnight(now);

    final data = DailyData(
      dayTitle: dayTitle(DateTime.tryParse(dState.dayKey) ?? now, dState.modifier, context.l10n),
      modifierLabel: context.l10n.modifierName(dState.modifier),
      modifierDescription: context.l10n.modifierDescription(dState.modifier),
      currentStreakDays: sState.totalStreakDays,
      currentCycleDay: sState.currentDay,
      clearCoinsReward: Economy.dailyClearCoins,
      completedToday: dState.completed,
      saverAvailable: saverOffer,
      saverStatus: saverStatus,
      trophyTierLabel: context.l10n.trophyName(sState.trophyTier),
      timeLeft: context.l10n.hoursMinutesLeft(h, m),
      ladderCoins: StreakState.ladder.map((r) => r.coins).toList(),
    );

    final screen = DailyScreen(
      data: data,
      onPlay: () {
        if (dState.timeLocked) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(context.l10n.clockOff)));
          return;
        }
        // A missed day is decided before playing: playing on without the
        // Leaf resets the streak, so the player gets the choice first.
        if (sState.hasSaverOffer) {
          _showSaverDialog(context, streak, wallet, ads);
          return;
        }
        context.go('/daily/play');
      },
      onBack: () => context.go('/'),
      onOpenSaver: sState.hasSaverOffer
          ? () => _showSaverDialog(context, streak, wallet, ads)
          : null,
    );
    final reminders = context.watch<ReminderCubit>();
    if (!dState.completed || !reminders.state.shouldAsk) return screen;
    // Right after a win the streak is worth keeping, so the question makes
    // sense here; it is asked once.
    return Stack(
      children: [
        screen,
        const ModalBarrier(color: AppColors.scrim, dismissible: false),
        ReminderPopup(
          onYes: () => turnOnReminders(context, via: 'prompt'),
          onNotNow: () => reminders.turnOff(via: 'prompt'),
        ),
      ],
    );
  }
}
