// OWNER: UI agent. Canvas: Saver.dc.html.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class StreakSaverDialog extends StatelessWidget {
  const StreakSaverDialog({
    super.key,
    required this.data,
    required this.onWatchAd,
    required this.onSaveWithCoins,
    required this.onDecline,
  });

  final StreakSaverData data;
  final VoidCallback onWatchAd;
  final VoidCallback onSaveWithCoins;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return PopupScrim(
      child: PopupCard(
        key: AppKeys.saverPopup,
        badge: context.l10n.streakSaverUpper,
        hero: const PipOnStone(PipPose.sad, width: 200, sparkles: false),
        children: [
          const SizedBox(height: 12),
          Text(
            context.l10n.saveStreakTitle,
            style: AppText.fredoka(24, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.saveStreakBody(
              data.nextDayBoosterText,
              data.nextDayCoins,
              data.nextDayNumber,
              data.currentStreakDays,
            ),
            style: AppText.nunito(14, color: AppColors.muted, weight: 700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Button 1: Watch ad to save
          GameButton(
            key: AppKeys.saverWatchAd,
            leading: const LineIconView(LineIcon.video, color: AppColors.goldOnGreen, size: 22),
            label: context.l10n.watchAdToSave,
            onTap: data.adAvailable ? onWatchAd : null,
          ),
          const SizedBox(height: 10),

          // Button 2: Save for 200 coins
          GameButton(
            key: AppKeys.saverCoins,
            tone: ButtonTone.cream,
            leading: const ArtIcon(Art.coin, size: 20),
            label: context.l10n.saveForCoins(data.coinCost),
            onTap: data.canAffordCoins ? onSaveWithCoins : null,
          ),
          const SizedBox(height: 8),

          // Button 3: Decline / reset
          TextButton(
            key: AppKeys.saverDecline,
            onPressed: onDecline,
            child: Text(context.l10n.letItReset, style: AppText.nunito(14, color: AppColors.muted, weight: 800)),
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.saverRule,
            style: AppText.nunito(11, color: AppColors.muted, weight: 700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
