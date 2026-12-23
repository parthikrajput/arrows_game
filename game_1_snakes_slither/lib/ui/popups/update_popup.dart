// OWNER: UI agent. "New update" popup shown on Home.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

class UpdatePopup extends StatelessWidget {
  const UpdatePopup({super.key, required this.forced, required this.onUpdate, required this.onLater});

  /// This build may no longer be played: no Later button.
  final bool forced;
  final VoidCallback onUpdate;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopupCard(
      key: AppKeys.updatePopup,
      badge: l.updateBadge,
      hero: const PipOnStone(PipPose.hero, width: 170),
      children: [
        const SizedBox(height: 10),
        Text(
          l.updateTitle,
          textAlign: TextAlign.center,
          style: AppText.serif(24, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          forced ? l.updateForcedBody : l.updateBody,
          textAlign: TextAlign.center,
          style: AppText.ui(14, weight: 700, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        GameButton(
          key: AppKeys.updateNow,
          label: l.updateNow,
          leading: const LineIconView(LineIcon.play, color: AppColors.goldOnGreen, size: 20),
          onTap: onUpdate,
        ),
        if (!forced) ...[
          const SizedBox(height: 6),
          TextButton(
            key: AppKeys.updateLater,
            onPressed: onLater,
            child: Text(l.updateLater, style: AppText.ui(14, color: AppColors.muted, weight: 800)),
          ),
        ],
      ],
    );
  }
}
