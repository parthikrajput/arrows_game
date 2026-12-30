# Spec: Game Review Popup

## Status
Implemented

## Type
New Feature

## Goal
Let players rate the game (1–5 stars) and leave an optional note, asking at a calm moment and never nagging once they have answered.

## Current State
- No review or rating prompt existed. Requested by the product owner on 2026-12-23.

## Proposed Change
- **When it opens:** after a map level is won, at the moment the player leaves the Level Complete popup (Next, after any Gift Basket, or Map).
  - First time: when 5 map levels have been played (won; replays count, the Daily Puzzle does not).
  - Closed without a review (Not now or the back button): it opens again after 10 more levels (5, 15, 25 …, counted from where the player closed it).
  - A review was sent: it never opens again.
  - Under 13 (or age question not answered): it never opens. A review is free text stored under an online id, which children must not have. A child's review still waiting from an older version is deleted, not sent.
- **What it holds:** title, 5 tappable stars with a word for the chosen rating, an optional note (500 characters), Send review (enabled once a star is chosen), Not now. After sending, a thank-you card with Continue.
- **Ads:** the interstitial check is skipped on the break where the review popup was shown, so a player never gets the popup and an ad back to back.
- **Where reviews go:** Firestore `reviews/{uid}` (anonymous Firebase sign-in, one document per player). Fields: rating, comment, level, levelsPlayed, locale, appVersion, platform, createdAt. Players cannot read reviews; they are read in the Firebase console.
- **Offline:** the popup is done for good as soon as Send is tapped. The review is kept in the save (`review.pending`) and sent when Firebase is ready on a later launch.
- **Save section `review`:** levelsPlayed, nextPromptAt, submitted, pending.
- **Analytics:** `review_prompt` (levels_played), `review_dismiss` (levels_played), `review_submit` (rating, has_comment).

## Affected Files
- lib/state/review_cubit.dart (new): counting, schedule, submit, retry.
- lib/services/review_service.dart (new): Firestore upload.
- lib/ui/popups/review_popup.dart (new): the popup.
- lib/features/gameplay/gameplay_route.dart: counts wins, shows the popup, skips that break's interstitial.
- lib/app/app.dart: provides ReviewCubit, retries a pending review after Firebase starts.
- lib/contracts/app_keys.dart, lib/l10n/app_en.arb.
- lib/services/analytics.dart (3 events), packages/puzzle_core/lib/src/logging/codes.dart (W-REV-001).
- firestore.rules (`reviews/{uid}`).
- test/review_test.dart (new), test/flow_test.dart.

## Design
- Reuses PopupScrim, PopupCard (badge "YOUR REVIEW", Pip on his stone: happy, then hero), ArtIcon stars, GameButton, the level-jump text field style.
- No new colours, fonts or widgets.

## Risks
- Google Play policy: this popup collects feedback inside the game and never sends only happy players to the store, so it does not gate store ratings. If a store rating link is added later, it must be offered to every player, whatever their stars.
- Firestore rules must be deployed (`firebase deploy --only firestore:rules`) before reviews can be saved; until then they stay pending on the device.
- Manual check: send a review in airplane mode, relaunch online, see the document in the console.

## Open Questions
- Should a "Rate on Google Play" button (Play In-App Review) be added after sending? Not built.

## Change Request History
- 2026-12-23 | Created and implemented: review popup after 5 levels, again every 10 levels after Not now, never after a review | New feature | Product owner
- 2026-12-26 | Players under 13 are never asked and nothing of theirs is sent; reviews added to the privacy page, the deletion page and the Data safety answers | Children's privacy (Play Families policy) | Product owner
