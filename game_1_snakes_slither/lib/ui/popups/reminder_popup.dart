// OWNER: UI agent. Asks about daily reminders after a Daily win.
import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

class ReminderPopup extends StatelessWidget {
  const ReminderPopup({super.key, required this.onYes, required this.onNotNow});
  final VoidCallback onYes;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopupCard(
      key: AppKeys.reminderPopup,
      badge: l.reminderBadge,
      hero: const PipOnStone(PipPose.happy, width: 170),
      children: [
        const SizedBox(height: 10),
        Text(
          l.reminderAskTitle,
          textAlign: TextAlign.center,
          style: AppText.serif(24, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          l.reminderAskBody,
          textAlign: TextAlign.center,
          style: AppText.ui(14, weight: 700, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        GameButton(key: AppKeys.reminderYes, label: l.reminderAskYes, onTap: onYes),
        const SizedBox(height: 6),
        TextButton(
          key: AppKeys.reminderNo,
          onPressed: onNotNow,
          child: Text(l.reminderAskNo, style: AppText.ui(14, color: AppColors.muted, weight: 800)),
        ),
      ],
    );
  }
}
