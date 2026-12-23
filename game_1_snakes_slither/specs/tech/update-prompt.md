# Spec: New Version Update Popup

## Status
Implemented

## Type
New Feature

## Goal
Tell players when a newer build is on Google Play, send them to it, and stay quiet once they have updated.

## Current State
- No update notice existed. Requested by the product owner on 2026-12-23.

## Proposed Change
- Remote Config keys `latest_version_code` (newest build on Play) and `min_version_code` (oldest build still allowed), both default 0 = off. The app compares them with its own build number (`appBuild`, the `+N` of pubspec.yaml, Android's versionCode).
- Home shows the popup over the screen when `latest_version_code` > this build. **Update now** opens the game's Play Store page (Play app first, web page as fallback). **Later** hides it until the next launch.
- When this build is below `min_version_code` the popup has no Later and Back does nothing (forced update).
- After the player updates, the new build is not older than `latest_version_code`, so the popup never shows again until the team raises the number for the next release.
- The update popup comes before the Starter Pack offer.
- Remote Config values are applied at launch from the previous launch's fetch, so a raised number reaches most players on their second launch after the change.
- Analytics: `update_prompt` (from_build, to_build, forced), `update_click` (from_build, to_build). Log code `W-UPD-001` when the Play page cannot be opened.

## Affected Files
- lib/contracts/app_info.dart (`appBuild`), test/app_info_test.dart
- lib/services/remote_config.dart (2 keys), lib/services/store_link.dart (new, url_launcher), lib/services/analytics.dart
- lib/state/update_cubit.dart (new), lib/app/app.dart, lib/app/router.dart (Home)
- lib/ui/popups/update_popup.dart (new), lib/contracts/app_keys.dart, lib/l10n/app_en.arb, app_gu.arb, app_hi.arb
- packages/puzzle_core/lib/src/logging/codes.dart, LOGGING_AND_ERROR_TRACKING.md
- pubspec.yaml (url_launcher), test/update_test.dart (new)

## Design
- Reuses PopupCard (badge "NEW UPDATE", Pip hero pose), GameButton, the ModalBarrier scrim used by the Starter Pack popup. No new colours or widgets.

## Risks
- `appBuild` must be raised together with the `+N` in pubspec.yaml at every release (test/app_info_test.dart fails otherwise).
- Release step: after the new build is live on Play, set `latest_version_code` in Remote Config to its build number. Raise `min_version_code` only for a build that must not be played any more.

## Change Request History
- 2026-12-23 | Created and implemented | New feature | Product owner
