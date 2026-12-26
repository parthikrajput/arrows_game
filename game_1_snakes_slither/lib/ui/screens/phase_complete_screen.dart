// OWNER: UI agent. Canvas: PhaseComplete.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class PhaseCompleteScreen extends StatelessWidget {
  const PhaseCompleteScreen({
    super.key,
    required this.stars,
    required this.maxStars,
    required this.onReplay,
    required this.onHome,
  });
  final int stars;
  final int maxStars;

  /// Opens the Level Map so a level can be replayed for 3 stars.
  final VoidCallback onReplay;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Scaffold(
    key: AppKeys.phaseCompleteScreen,
    body: CreamBackground(
      child: SafeArea(
        child: CenteredColumn(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              children: [
                PlainPill(text: context.l10n.phaseCompleteBadge),
                const SizedBox(height: 8),
                const PipOnStone(PipPose.hero, width: 235),
                const SizedBox(height: 6),
                PopIn(child: GoldHeading(context.l10n.gardenHero, key: AppKeys.gardenHeroBadge, size: 46)),
                const SizedBox(height: 4),
                const Flourish(leaf: true),
                const SizedBox(height: 12),
                Text(context.l10n.phaseCompleteBody, textAlign: TextAlign.center, style: AppText.ui(16, height: 1.4)),
                const SizedBox(height: 16),
                CreamCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const ArtIcon(Art.star, size: 28),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('${fmt(stars)} / ${fmt(maxStars)}', style: AppText.fredoka(24)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TipBox(
                  child: Text(
                    context.l10n.phase2Soon,
                    textAlign: TextAlign.center,
                    style: AppText.serif(18, color: AppColors.bronze),
                  ),
                ),
                const SizedBox(height: 18),
                GameButton(key: AppKeys.phaseReplay, label: context.l10n.replayFor3Stars, onTap: onReplay),
                const SizedBox(height: 10),
                GameButton(key: AppKeys.phaseHome, label: context.l10n.home, tone: ButtonTone.cream, onTap: onHome),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
