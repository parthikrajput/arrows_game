// OWNER: UI agent. Canvas: Daily.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class DailyScreen extends StatelessWidget {
  const DailyScreen({super.key, required this.data, required this.onPlay, required this.onBack, this.onOpenSaver});

  final DailyData data;
  final VoidCallback onPlay;
  final VoidCallback onBack;
  final VoidCallback? onOpenSaver;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: AppKeys.dailyScreen,
      body: CreamBackground(
        child: SafeArea(
          child: CenteredColumn(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
                  child: SizedBox(
                    height: 50,
                    child: Row(
                      children: [
                        RoundButton(
                          label: context.l10n.back,
                          onTap: onBack,
                          child: const LineIconView(LineIcon.back, size: 20),
                        ),
                        const Spacer(),
                        PlainPill(
                          height: 38,
                          leading: const _ClockIcon(),
                          text: data.timeLeft.isNotEmpty ? data.timeLeft : context.l10n.today,
                        ),
                      ],
                    ),
                  ),
                ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      children: [
                        // Hero Art
                        Image.asset(
                          'assets/images/hero/daily_slab.webp',
                          height: 190,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          filterQuality: FilterQuality.medium,
                        ),
                        const SizedBox(height: 8),
                        InkHeading(context.l10n.dailyJunglePuzzle, size: 31),
                        const SizedBox(height: 4),
                        const Flourish(leaf: true),
                        const SizedBox(height: 6),
                        Text(
                          context.l10n.dailySubtitle(data.clearCoinsReward, data.dayTitle, data.modifierLabel),
                          style: AppText.ui(16, color: AppColors.inkMuted),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),

                        // Streak Card
                        StoneCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      context.l10n.jungleStreak,
                                      style: AppText.fredoka(18, color: AppColors.textPrimary),
                                    ),
                                  ),
                                  PlainPill(
                                    leading: const ArtIcon(Art.flame, size: 22),
                                    text: context.l10n.streakDays(data.currentStreakDays),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              // 7-day Ladder
                              Row(
                                children: [
                                  for (var i = 1; i <= 7; i++)
                                    Expanded(
                                      child: _DayStep(
                                        dayIndex: i,
                                        currentCycleDay: data.currentCycleDay,
                                        coins: data.ladderCoins.length >= i ? data.ladderCoins[i - 1] : 50,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Sub-cards (Saver & Trophy)
                        Row(
                          children: [
                            Expanded(
                              child: Pressable(
                                key: AppKeys.dailySaver,
                                onTap: data.saverAvailable ? onOpenSaver : null,
                                semanticLabel: context.l10n.saverSemantic(data.saverStatus),
                                child: StoneCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.l10n.streakSaver,
                                        style: AppText.nunito(12, color: AppColors.muted, weight: 800),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        data.saverStatus,
                                        style: AppText.fredoka(
                                          15,
                                          color: data.saverAvailable ? AppColors.emerald : AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: StoneCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.l10n.cycleTrophy,
                                      style: AppText.nunito(12, color: AppColors.muted, weight: 800),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(data.trophyTierLabel, style: AppText.fredoka(15, color: AppColors.bronze)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Action
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: GameButton(
                    key: AppKeys.dailyPlay,
                    height: 58,
                    fontSize: 20,
                    leading: data.completedToday
                        ? null
                        : const LineIconView(LineIcon.play, size: 22, color: AppColors.goldOnGreen),
                    label: data.completedToday ? context.l10n.completedCheck : context.l10n.playToday,
                    onTap: data.completedToday ? null : onPlay,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayStep extends StatelessWidget {
  const _DayStep({required this.dayIndex, required this.currentCycleDay, required this.coins});

  final int dayIndex;
  final int currentCycleDay;
  final int coins;

  @override
  Widget build(BuildContext context) {
    final isDone = dayIndex < currentCycleDay;
    final isCurrent = dayIndex == currentCycleDay;
    final isLast = dayIndex == 7;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.l10n.dayShort(dayIndex), style: AppText.nunito(11, color: AppColors.muted, weight: 800)),
        const SizedBox(height: 4),
        SizedBox(
          width: 40,
          height: 44,
          child: isDone || isCurrent
              ? GoldEdge(
                  fill: isDone ? _done : kGoldButton,
                  radius: 11,
                  highlight: true,
                  child: Center(
                    child: isDone
                        ? const SizedBox(width: 18, height: 14, child: CustomPaint(painter: _TickPainter()))
                        : isLast
                        ? const ArtIcon(Art.crown, size: 28)
                        : const LineIconView(LineIcon.play, size: 18, color: AppColors.brownOnGold),
                  ),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: kWell,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppColors.innerLine),
                  ),
                  child: Center(child: ArtIcon(isLast ? Art.crown : Art.coin, size: isLast ? 28 : 22)),
                ),
        ),
        const SizedBox(height: 4),
        Text('$coins', style: AppText.fredoka(12, color: AppColors.textPrimary)),
      ],
    );
  }
}

const _done = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [AppColors.doneTop, AppColors.doneBottom],
);

class _TickPainter extends CustomPainter {
  const _TickPainter();
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(1, size.height * .55)
      ..lineTo(size.width * .38, size.height - 1)
      ..lineTo(size.width - 1, 1),
    Paint()
      ..color = AppColors.creamText
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
  @override
  bool shouldRepaint(_TickPainter o) => false;
}

class _ClockIcon extends StatelessWidget {
  const _ClockIcon();
  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: 18, child: CustomPaint(painter: _ClockPainter()));
}

class _ClockPainter extends CustomPainter {
  const _ClockPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = AppColors.bronze
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, size.width / 2 - 1, p);
    canvas.drawLine(c, c + Offset(0, -size.height * .27), p);
    canvas.drawLine(c, c + Offset(size.width * .2, size.height * .1), p);
  }

  @override
  bool shouldRepaint(_ClockPainter o) => false;
}
