Source docs: ../tech/analytics.md, daily-challenge-and-streak.md

# Spec: Daily Reminders (phone notifications)

## Status
Implemented

## Type
New Feature

## Goal
Bring players back for the Daily and help them keep their Jungle Streak, without spam.

## Current State
- The game had no notifications. Requested by the product owner on 2026-12-25.

## Proposed Change
- The phone schedules the reminders itself (flutter_local_notifications). No server, no push, no new data leaves the phone except the two analytics events below.
- At most one reminder a day, planned 7 days ahead; a player who stays away longer hears nothing more. Local time:

| Days since last clear | Reminder | Time |
|---|---|---|
| 1, streak running | Streak ends at midnight | 19:00 |
| 2, Streak Saver not used this cycle | Streak can still be saved | 10:00 |
| Anything else | Today's Daily and its modifier | 10:00 |

- After Day 7 the ladder starts over, so the next day gets the Daily reminder, not the streak warning.
- Nothing before L15 is cleared or while the device clock is moved back.
- Off by default. Asked once on the Daily screen after a Daily win; Android 13+ then shows its own question. Settings has a "Daily reminders" switch. If Android blocks notifications, a message links to the phone's settings.
- Never offered to under-13s (age gate): no question, no switch, nothing scheduled.
- Every Daily clear, streak change and return to the game makes a new plan and removes shown reminders.
- A tap opens the Daily screen. A board in play is never thrown away, and a forced update stays on screen.
- Analytics: `reminder_set` (on, via: prompt/settings/system), `reminder_open` (kind). Log code `W-REM-001`.

## Affected Files
- lib/state/reminder_plan.dart (rules), lib/state/reminder_cubit.dart, lib/services/reminder_service.dart, lib/features/meta/reminders.dart, lib/ui/popups/reminder_popup.dart (all new)
- lib/app/{app,router}.dart, lib/features/meta/daily_route.dart, lib/ui/screens/settings_screen.dart, lib/ui/popups/popups.dart, lib/contracts/app_keys.dart, lib/l10n/*.arb
- android: app/build.gradle.kts (compileSdk 37, desugaring), AndroidManifest.xml, res/drawable/ic_stat_reminder.xml, res/raw/keep.xml
- test/reminder_test.dart (new)

## Risks
- Android starts the app unseen to show a reminder, and the game's Dart code then runs too. Planning happens only while the game is on screen; otherwise it would remove the reminder being shown.
- Times are inexact (Android may delay them), so no exact-alarm permission is needed. After changing time zone the times are off until the next launch.
- Some phone makers stop scheduled alarms of apps the player force-stops or that battery savers restrict.

## Not Included
- Lucky Wheel and "come back" reminders, and push from a server.

## Change Request History
- 2026-12-25 | Created and implemented | New feature | Product owner
- 2026-12-26 | Hindi and Gujarati removed; the game is English only | Product decision | user
