import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../l10n.dart';

/// The Play Games account already holds a save: the player keeps one of the
/// two. There is no "cancel"; the choice decides which save survives.
class CloudConflictDialog extends StatelessWidget {
  const CloudConflictDialog({
    super.key,
    required this.device,
    required this.cloud,
    required this.onKeepDevice,
    required this.onKeepCloud,
  });

  final SaveSummaryData device;
  final SaveSummaryData cloud;
  final VoidCallback onKeepDevice;
  final VoidCallback onKeepCloud;

  Widget _summary(BuildContext context, String title, SaveSummaryData s) => StoneCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Column(
      children: [
        Text(title, style: AppText.ui(15, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        Text(
          context.l10n.cloudSaveSummary(s.level, s.stars, s.coins),
          style: AppText.ui(13, color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: PopupScrim(
      child: PopupCard(
        key: AppKeys.cloudConflictPopup,
        badge: context.l10n.cloudConflictBadge,
        children: [
          const SizedBox(height: 8),
          Text(
            context.l10n.cloudConflictTitle,
            style: AppText.serif(22, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.cloudConflictBody,
            style: AppText.ui(14, color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          _summary(context, context.l10n.cloudThisDevice, device),
          const SizedBox(height: 8),
          _summary(context, context.l10n.cloudSaved, cloud),
          const SizedBox(height: 18),
          GameButton(key: AppKeys.cloudKeepDevice, label: context.l10n.cloudKeepDevice, onTap: onKeepDevice),
          const SizedBox(height: 10),
          GameButton(
            key: AppKeys.cloudKeepCloud,
            tone: ButtonTone.cream,
            label: context.l10n.cloudKeepCloud,
            onTap: onKeepCloud,
          ),
        ],
      ),
    ),
  );
}
