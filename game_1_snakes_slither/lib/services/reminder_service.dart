import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;
import 'package:timezone/timezone.dart' as tz;

import '../logging/app_logger.dart';

enum ReminderKind { streakEnding, streakSaver, dailyReady }

/// A reminder in the player's language, ready for the phone to show.
class ReminderMessage {
  const ReminderMessage({required this.when, required this.title, required this.body, required this.payload});
  final DateTime when;
  final String title;
  final String body;

  /// Comes back when the player taps it.
  final String payload;
}

/// Reminders the phone shows by itself, without a server or the network.
abstract class ReminderService {
  /// False hides everything about reminders.
  bool get supported;

  Future<void> start(void Function(String payload) onTap);

  /// Asks the player when Android needs it. True when reminders may be shown.
  Future<bool> requestPermission();
  Future<bool> allowed();
  Future<void> openSystemSettings();

  /// Payload of the reminder that opened the current screen, if one did.
  Future<String?> launchPayload();

  /// Removes shown and waiting reminders, then schedules [messages].
  Future<void> replaceAll(List<ReminderMessage> messages, {required String channelName});
}

/// Tests, web and desktop.
class NoReminders implements ReminderService {
  @override
  bool get supported => false;
  @override
  Future<void> start(void Function(String payload) onTap) async {}
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<bool> allowed() async => false;
  @override
  Future<void> openSystemSettings() async {}
  @override
  Future<String?> launchPayload() async => null;
  @override
  Future<void> replaceAll(List<ReminderMessage> messages, {required String channelName}) async {}
}

class LocalReminders implements ReminderService {
  static bool get available => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _channel = 'daily_reminders';
  static const _icon = 'ic_stat_reminder';

  final _plugin = FlutterLocalNotificationsPlugin();
  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// A reminder that can't be shown must never disturb the game.
  Future<T> _guard<T>(String what, T fallback, Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      AppLogger.instance.warn('reminder', LogCodes.reminderFailure, '$what failed', {'error': '$e'});
      return fallback;
    }
  }

  @override
  bool get supported => available;

  @override
  Future<void> start(void Function(String payload) onTap) => _guard('start', null, () async {
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings(_icon)),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload case final p?) onTap(p);
      },
    );
  });

  @override
  Future<bool> requestPermission() =>
      _guard('permission', false, () async => await _android?.requestNotificationsPermission() ?? false);

  @override
  Future<bool> allowed() => _guard('allowed', false, () async => await _android?.areNotificationsEnabled() ?? false);

  @override
  Future<void> openSystemSettings() =>
      _guard('settings', null, () async => await _android?.openAppNotificationSettings());

  @override
  Future<String?> launchPayload() => _guard('launch', null, () async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    return d != null && d.didNotificationLaunchApp ? d.notificationResponse?.payload : null;
  });

  @override
  Future<void> replaceAll(List<ReminderMessage> messages, {required String channelName}) =>
      _guard('schedule', null, () async {
        await _plugin.cancelAll();
        for (final (i, m) in messages.indexed) {
          await _plugin.zonedSchedule(
            id: i,
            title: m.title,
            body: m.body,
            payload: m.payload,
            // The exact moment, so no time zone database is needed.
            scheduledDate: tz.TZDateTime.from(m.when, tz.UTC),
            // A few minutes late is fine; exact alarms need another permission.
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                _channel,
                channelName,
                styleInformation: BigTextStyleInformation(m.body),
              ),
            ),
          );
        }
      });
}
