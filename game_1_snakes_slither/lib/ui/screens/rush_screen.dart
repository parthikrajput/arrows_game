// OWNER: UI agent. Canvas: RushIntro.dc.html, Rush.dc.html, RushResults.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

String _clock(int ms) {
  final s = (ms / 1000).ceil();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Evening light over the paper, so the golden board glows.
class _RushBackground extends StatelessWidget {
  const _RushBackground({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => PaperBackground(
    style: PaperStyle.fern,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, .1),
          radius: 1,
          colors: [Color(0x66FFD978), Color(0x40F0C35A), Color(0x1FC9973F)],
          stops: [0, .55, 1],
        ),
      ),
      child: child,
    ),
  );
}

class _CoinPillGold extends StatelessWidget {
  const _CoinPillGold({required this.coins});
  final int coins;
  @override
  Widget build(BuildContext context) => SizedBox(
    key: AppKeys.rushCoins,
    height: 40,
    child: GoldEdge(
      fill: kGoldButton,
      radius: 20,
      highlight: true,
      child: Padding(
        padding: const EdgeInsets.only(left: 8, right: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ArtIcon(Art.coin, size: 25),
            const SizedBox(width: 6),
            Text('+$coins', style: AppText.ui(18, weight: 700, color: AppColors.brownOnGold)),
          ],
        ),
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => StoneCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Column(
      children: [
        Text(value, style: AppText.serif(24)),
        Text(label, style: AppText.ui(13, color: AppColors.inkMuted)),
      ],
    ),
  );
}

/// Bonus round intro: rules and START.
class RushIntroPopup extends StatelessWidget {
  const RushIntroPopup({super.key, required this.data, required this.onStart, required this.onSkip});
  final RushData data;
  final VoidCallback onStart;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rules = [
      ('${data.seconds}', l.rushSecondsTapFast(data.seconds)),
      ('+${data.perSnake}', l.rushPerSnake(data.perSnake)),
      ('${data.total}', l.rushClearAll(data.fullClearBonus, data.total)),
      ('', l.rushNoHearts),
    ];
    return PopupCard(
      key: AppKeys.rushIntroDialog,
      badge: l.rushBadgeAfter(data.afterLevel),
      children: [
        GoldHeading(l.rushTitle, size: 32),
        const SizedBox(height: 4),
        const Flourish(),
        const SizedBox(height: 14),
        for (final (icon, text) in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 36,
                  child: icon.isEmpty
                      ? const Center(child: ArtIcon(Art.heartEmpty, size: 30))
                      : GoldEdge(
                          fill: kGoldButton,
                          radius: 10,
                          child: Center(
                            child: FittedBox(
                              child: Text(icon, style: AppText.ui(16, weight: 700, color: AppColors.brownOnGold)),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: AppText.nunito(15))),
              ],
            ),
          ),
        const SizedBox(height: 8),
        GameButton(key: AppKeys.rushIntroStart, label: l.start, onTap: onStart),
        const SizedBox(height: 6),
        TextButton(
          key: AppKeys.rushIntroSkip,
          onPressed: onSkip,
          child: Text(l.skip, style: AppText.nunito(14, color: AppColors.muted)),
        ),
      ],
    );
  }
}

/// The 30-second round. [board] is the ready-made board widget.
class RushScreen extends StatelessWidget {
  const RushScreen({super.key, required this.data, required this.board, required this.onSkip});
  final RushData data;
  final Widget board;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final frac = (data.msLeft / (data.seconds * 1000)).clamp(0.0, 1.0);
    return Scaffold(
      key: AppKeys.rushScreen,
      backgroundColor: AppColors.paper,
      body: _RushBackground(
        child: SafeArea(
          child: CenteredColumn(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: GoldHeading(context.l10n.rushTitle, size: 30)),
                      const SizedBox(width: 8),
                      _CoinPillGold(coins: data.coins),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    label: context.l10n.secondsLeft((data.msLeft / 1000).ceil()),
                    child: ProgressBar(key: AppKeys.rushProgressBar, value: frac, height: 18),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          key: AppKeys.rushTimer,
                          value: _clock(data.msLeft),
                          label: context.l10n.timeLeftLower,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stat(
                          key: AppKeys.rushCounter,
                          value: '${data.cleared} / ${data.total}',
                          label: context.l10n.snakesOut,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Center(child: board),
                        ),
                        if (!data.playing && data.countdown > 0)
                          IgnorePointer(
                            child: GoldHeading('${data.countdown}', key: ValueKey(data.countdown), size: 110),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    context.l10n.rushPlayHint(data.fullClearBonus, data.total),
                    textAlign: TextAlign.center,
                    style: AppText.ui(15),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    key: AppKeys.rushSkipButton,
                    onPressed: onSkip,
                    child: Text(
                      context.l10n.rushSkipKeep(data.coins),
                      style: AppText.ui(15, weight: 700, color: AppColors.link),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RushResultsPopup extends StatelessWidget {
  const RushResultsPopup({super.key, required this.data, required this.onContinue, required this.onMap});
  final RushResultData data;
  final VoidCallback onContinue;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) => PopupCard(
    key: AppKeys.rushResultsDialog,
    badge: context.l10n.rushTitleUpper,
    children: [
      InkHeading(data.bonus > 0 ? context.l10n.rushComplete : context.l10n.timesUp),
      const SizedBox(height: 4),
      const Flourish(),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const ArtIcon(Art.coin, size: 30),
          const SizedBox(width: 6),
          Text('+${data.totalCoins}', style: AppText.fredoka(34, color: AppColors.bronze)),
        ],
      ),
      const SizedBox(height: 12),
      CreamCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          children: [
            _row(context.l10n.goldenSnakesOut, '${data.cleared} / ${data.total} · +${data.snakeCoins}'),
            _row(context.l10n.fullClearBonus, data.bonus > 0 ? '+${data.bonus}' : '—'),
            _row(context.l10n.timeLeft, _clock(data.msLeft)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      GameButton(
        key: AppKeys.rushResultsContinue,
        label: data.nextLevel == null ? context.l10n.continueLabel : context.l10n.continueToLevel(data.nextLevel!),
        onTap: onContinue,
      ),
      const SizedBox(height: 6),
      TextButton(
        key: AppKeys.rushResultsMap,
        onPressed: onMap,
        child: Text(context.l10n.map, style: AppText.nunito(14, color: AppColors.muted)),
      ),
    ],
  );

  Widget _row(String a, String b) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(a, style: AppText.nunito(14, color: AppColors.muted)),
        ),
        Text(b, style: AppText.fredoka(16)),
      ],
    ),
  );
}
