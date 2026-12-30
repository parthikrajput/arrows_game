import '../services/reminder_service.dart';
import '../services/time_guard.dart';
import 'daily_cubit.dart';
import 'streak_cubit.dart';

/// One reminder to show at a local time.
class PlannedReminder {
  const PlannedReminder({
    required this.kind,
    required this.when,
    required this.streakDay,
    required this.coins,
    required this.modifier,
  });
  final ReminderKind kind;
  final DateTime when;

  /// Streak day that the Daily of that date clears, and its coins.
  final int streakDay;
  final int coins;
  final DailyModifier modifier;
}

/// Works out the coming reminders as if the player doesn't open the game
/// again; playing makes a new plan. At most one a day, for a week.
class ReminderPlan {
  const ReminderPlan._();

  static const daysAhead = 7;

  /// Local hours: mornings for something new, evening for the last call.
  static const morningHour = 10;
  static const eveningHour = 19;

  static List<PlannedReminder> build({
    required DateTime now,
    required String todayKey,
    required DailyState daily,
    required StreakState streak,
    required DailyModifier Function(DateTime date) modifierFor,

    /// Day that already had its reminder.
    String? firedDayKey,
  }) {
    if (!daily.unlocked || daily.timeLocked) return const [];
    final today = DateTime.parse(todayKey);
    final out = <PlannedReminder>[];
    for (var i = 0; i < daysAhead; i++) {
      final date = DateTime(today.year, today.month, today.day + i);
      final key = TimeGuard.keyOf(date);
      if (key == firedDayKey || (i == 0 && daily.completed)) continue;

      // Days since the last clear, on that date.
      final gap = streak.lastClearedDayKey.isEmpty ? null : TimeGuard.daysBetween(streak.lastClearedDayKey, key);
      if (gap != null && gap <= 0) continue;
      // Right after Day 7 the ladder starts over, so there is nothing to lose.
      final running = streak.currentDay > 1;
      final kind = switch (gap) {
        1 when running => ReminderKind.streakEnding,
        2 when running && !streak.cycleSaverUsed => ReminderKind.streakSaver,
        _ => ReminderKind.dailyReady,
      };
      final day = kind == ReminderKind.dailyReady ? 1 : streak.currentDay;
      final when = DateTime(
        date.year,
        date.month,
        date.day,
        kind == ReminderKind.streakEnding ? eveningHour : morningHour,
      );
      if (!when.isAfter(now)) continue;
      out.add(
        PlannedReminder(
          kind: kind,
          when: when,
          streakDay: day,
          coins: StreakState.ladder[(day - 1).clamp(0, 6)].coins,
          modifier: modifierFor(date),
        ),
      );
    }
    return out;
  }
}
