import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/reminder_service.dart';
import '../../state/reminder_cubit.dart';
import '../../state/reminder_plan.dart';
import '../l10n_logic.dart';

/// Turns reminders on, or says where to allow them when Android blocks them.
Future<void> turnOnReminders(BuildContext context, {required String via}) async {
  final cubit = context.read<ReminderCubit>();
  final ok = await cubit.turnOn(via: via);
  if (ok || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(context.l10n.remindersBlocked),
        action: SnackBarAction(label: context.l10n.openPhoneSettings, onPressed: cubit.openSystemSettings),
      ),
    );
}

(String, String) reminderTexts(AppLocalizations l, PlannedReminder r) => switch (r.kind) {
  ReminderKind.streakEnding => (l.remindStreakTitle, l.remindStreakBody(r.coins, r.streakDay)),
  ReminderKind.streakSaver => (l.remindSaverTitle, l.remindSaverBody(r.streakDay)),
  ReminderKind.dailyReady => (l.remindDailyTitle(l.modifierName(r.modifier)), l.modifierDescription(r.modifier)),
};
