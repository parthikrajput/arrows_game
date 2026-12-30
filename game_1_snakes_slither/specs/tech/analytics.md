# Spec: Product Analytics (GA4)

## Status
Implemented

## Type
Improvement

## Goal
Answer a fixed list of design, retention and revenue questions from Firebase Analytics / GA4, with events that GA4 can report on: text dimensions, number metrics, consent first, and no per-tap events.

## Question List (final)
"Level" = a numbered level (1–500). The Daily Jungle Puzzle is tracked separately (`daily_*` events, `mode = daily`). Questions marked (adapted) replace the original game's version with this game's equivalent.

**1. Too hard or too easy? (design)**
1.1 Which levels have the highest fail rate and quit rate?
1.2 Which levels are a difficulty spike compared with the level before (same tier)?
1.3 How many attempts does it take to win?
1.4 (adapted) Do players win close to par (`moves` vs `par_moves`), and how many hearts do they lose?
1.5 (adapted) Is a level slow because it is hard or because it is big? Compare `duration_s`, `moves`, `snakes` and `grid`.
1.6 (adapted) Do hard levels push players toward Hint / Shield / Hammer, revives or restarts, and does that help them win?

**2. Where do we lose players? (retention)**
2.1 (adapted) What share of new players reach L10 (first Gift Basket), L15 (Daily unlock, Shield), L25 (Hammer, first Rush), L50, L100 and L101 (Bamboo Grove)?
2.2 Which level is the last one most players ever see?
2.3 (adapted) How many players stop right after a fail or after running out of hearts? (No lives/energy system: retry is free.)
2.4 Do quits on a level come from players who are failing, or from players who are done for the day?
2.5 Day 1 / 7 / 30 retention, and which first-session behaviour predicts coming back?
2.6 Does the FTUE lose people? Funnel for L1–L5 and `ftue_step`.

**3. Second Chance (adapted from "gating")**
3.1 How often do players hit 0 hearts, and what do they do: ad revive, coin refill, decline, or leave?
3.2 Does running out of hearts cluster on the levels with the highest fail rate?

**4. Ads (revenue)**
4.1 Ad revenue per daily active user, split by placement.
4.2 Which rewarded placement has the best opt-in rate (shown ÷ offered), and which is ignored?
4.3 Do ads cause quits? Retention of players who see more ads vs fewer.
4.4 (adapted) How many players double their level-clear coins with the 2X Win ad?

**5. Purchases (revenue)**
5.1 Conversion (share of players who buy) and what buyers have in common.
5.2 Which screen do first purchases come from (shop, starter_popup, vip)?
5.3 (adapted) Starter Pack: shown at L15, bought within 48 h? (Phase 1 has no accounts, so the sign-in question is dropped.)

**6. Content and engagement**
6.1 (adapted) How often is the Daily Jungle Puzzle played and cleared, and how long are streaks (`streak_update.day`, `total_days`)?
6.2 (adapted) Do Gift Baskets, Golden Slither Rush and the Lucky Lily Wheel bring players back, or only heavy players?
6.3 (adapted) Which biomes (tiers) do players like? Quit rate vs win rate per tier; and per mechanic intro level (`slot = intro`).

**7. Technical health**
7.1 Crash-free users (Crashlytics) and `app_error` counts by app version and device.
7.2 (adapted) Frame-rate problems on particular content: `level_perf` jank % per tier / level and device tier.
7.3 Which app versions still send events without `level_id` (builds from before this spec)?

**8. Boosters**
8.1 Use rate per booster, as a share of levels and of players.
8.2 Is a booster almost never used (unclear, or locked too late)?
8.3 Of players who reach the unlock level (L3 Hint, L15 Shield, L25 Hammer), how many use it within the next 5 levels?
8.4 When a booster runs out, what does the player pick: buy single, buy pack, or dismiss?
8.5 How often is "can't afford" the reason (`not_enough_coins`)?
8.6 (adapted) Coins spent on boosters vs Heart Berry Refill vs Streak Saver (no cosmetics in Phase 1).

## Current State (before this change)
- One wrapper (`Analytics`) with an allow-list, but: no Firebase backend, `level` sent as a **number** (GA4 dimension shows `(not set)`), no attempt count, no duration, no quit event, no user properties, purchases without price/currency, Daily play not tracked, and 7 allowed events never fired (`ad_show`, `daily_clear`, `streak_update`, `spin_result`, `streak_saver`, `time_lock`, `ad_fail`).
- "Share diagnostics" defaulted to **off** (06 §5.6 shows it on), so almost no data would have been sent.

## Proposed Change (done)
- **One door:** `lib/services/analytics.dart`. It converts `level` into `level_id` / `tier` / `slot` (text), turns bools into `yes`/`no`, trims text to 100 characters, and enforces the event allow-list and Firebase limits.
- **Consent:** events and user properties are held until the age gate is passed, then sent in order. With "Share diagnostics" off they are dropped. Native auto-collection is off in AndroidManifest.xml / Info.plist until the app enables it, and no advertising ID is collected.
- **Gameplay:** `lib/features/gameplay/play_tracker.dart` sends only start and end-of-attempt summaries (never per tap or move). The attempt number is persisted, and the play clock stops while paused or on Second Chance.
- **Coins:** `WalletCubit.earn(source)` / `spend(sink, item)` are the only places coins are logged.
- **Ads:** `AdsCubit` logs `ad_offer` / `ad_show` / `ad_fail`, plus `ad_revenue` per paid impression (AdMob paid event).
- **Purchases:** `iap_start` → `iap_fail` or Firebase's standard `purchase` (value, currency, transaction_id, source), after server verification only.
- **User properties:** `level_band`, `payer`, `vip`, `device_tier`, `audience`.

## Event Inventory
Common context on gameplay events: `level_id`, `tier`, `slot` (text; numbered levels) or `day_key`, `modifier` (Daily); `mode` (`level` / `daily`); `attempt` (number). T = text, N = number.

| Event | Parameters (beyond context) | Fired in |
|---|---|---|
| level_start / daily_start | retry T, snakes N, grid T | `PlayTracker.start` (bloc start, restart) |
| level_win / daily_clear | moves N, duration_s N, hearts_lost N, hints N, shields N, hammers N, revives N, stars T, par_moves N, moves_over_par N, first_clear T | `PlayTracker.win` |
| level_fail / daily_fail | summary + reason T (declined, no_options) | `PlayTracker.fail` |
| level_quit / daily_quit | summary + reason T (exit, restart), hearts_left N, on_second_chance T | bloc `close()` / restart |
| out_of_hearts | moves N, duration_s N, ad_offered T, refill_offered T, revives N | bloc `_settle` |
| revive | type T (ad, coins) | bloc revive handlers |
| booster_use | booster T, moves N | bloc booster handlers |
| booster_out | booster T, choice T (single, pack, dismiss), can_afford T | gameplay_route mini shop |
| hint_fail | — | bloc `_giveHint` |
| softlock | moves N | bloc `_onWayFound` (Stuck sheet) |
| gift_open / chest_open | coins N | bloc `_win` |
| level_perf | frames N, jank_pct N, p95_raster_ms N (device tier = user property) | gameplay_route on win/fail |
| coins_earn | source T, amount N, balance N | `WalletCubit.earn` |
| coins_spend | sink T, item T, amount N, balance N | `WalletCubit.spend` |
| not_enough_coins | sink T, item T, need N, have N | `WalletCubit.spend` |
| ad_offer | placement T, ready T | `AdsCubit.offered` (revive, win_2x, shop_free_coins, wheel_extra_spin, streak_saver) |
| ad_show | format T, placement T, earned T (rewarded) / level ctx (interstitial, sent only when the ad really showed) | `AdsCubit` |
| ad_fail | format T, placement T, code T | `AdsCubit` / AdMob callbacks |
| ad_revenue | format T, placement T, ad_value N, ad_currency T | AdMob paid event via `AdsCubit` |
| iap_start | product T, source T | `IapCubit.buy` |
| iap_fail | product T, reason T, source T | `IapCubit` |
| purchase (standard) | value N, currency T, transaction_id T, product T, source T | `IapCubit._grant` |
| iap_purchase | product T, restored T | `IapCubit._grant` |
| rush_end | level ctx, cleared N, total N, coins N, full_clear T, skipped T (also sent for Skip on the intro) | `RushCubit._finish` |
| spin_result | segment T, prize T, via T | `WheelCubit._grant` |
| streak_update | day N, total_days N, trophy T | `StreakCubit.onDailyCompleted` |
| streak_saver | via T (ad, coins, decline), day N | `StreakCubit` |
| time_lock | delta_h N | `TimeGuard.observe` (once per launch) |
| ftue_step | step T | `TutorialCubit` |
| consent_result | age_group T | app (age gate done) |
| reminder_set | on N, via T (prompt, settings, system) | `ReminderCubit` |
| reminder_open | kind T (streakEnding, streakSaver, dailyReady) | app (reminder tapped) |
| app_error | code T, category T, fatal T | `AnalyticsErrorSink` (once per code per session) |

User properties: `level_band` (0, 1-10, 11-25, 26-50, 51-100, 101-200 … 500), `payer` (yes/no), `vip` (yes/no), `device_tier` (low/mid/high), `audience` (child/general).

## Question-to-Signal Table
All rows are **Needs GA4 definitions** until the checklist below is done in the console; after that they are answerable from data collected from then on.

| Q | Signals |
|---|---|
| 1.1 | level_fail, level_quit ÷ level_start by level_id |
| 1.2 | win rate and attempt per level_id, compared within tier |
| 1.3 | level_win.attempt |
| 1.4 | level_win.moves_over_par, hearts_lost, stars |
| 1.5 | level_win.duration_s, moves, snakes, grid |
| 1.6 | hints / shields / hammers / revives on win vs fail; level_quit reason=restart |
| 2.1 | level_win first_clear=yes by level_id, new-user segment (first_open) |
| 2.2 | last level_start per user (Exploration: path / user lifetime) |
| 2.3 | level_fail or out_of_hearts as the last event of a session |
| 2.4 | level_quit.on_second_chance, hearts_left, reason vs session end |
| 2.5 | GA4 retention (built-in) + first-session events |
| 2.6 | funnel L1–L5 level_start/level_win + ftue_step |
| 3.1 | out_of_hearts → revive(type) / level_fail(reason) / level_quit |
| 3.2 | out_of_hearts by level_id vs fail rate |
| 4.1 | ad_revenue (ad_value by placement) ÷ DAU; total from AdMob-linked ad_impression |
| 4.2 | ad_show (rewarded, earned) ÷ ad_offer by placement |
| 4.3 | ad_show count per user vs retention |
| 4.4 | ad_show placement=win_2x earned=yes ÷ ad_offer placement=win_2x |
| 5.1 | purchase (built-in purchasers) + user properties |
| 5.2 | purchase.source; iap_start.source |
| 5.3 | iap_start / purchase product=starter_pack |
| 6.1 | daily_start, daily_clear, streak_update.day / total_days |
| 6.2 | gift_open, rush_end, spin_result vs returning users |
| 6.3 | win / quit rate by tier and slot=intro |
| 7.1 | Crashlytics + app_error by app_version, device |
| 7.2 | level_perf.jank_pct by tier / level_id, segmented by the device_tier user property |
| 7.3 | events where level_id is (not set), by app_version |
| 8.1–8.3 | booster_use by booster, level_id; first use after unlock level |
| 8.4 | booster_out.choice |
| 8.5 | not_enough_coins by sink / item |
| 8.6 | coins_spend.amount by sink |

## GA4 Custom Definitions Checklist
Create under GA4 → Admin → Custom definitions. Nothing is back-filled, so do this before launch.

**Event-scoped dimensions (38 of 50):** level_id, tier, slot, mode, day_key, modifier, retry, grid, stars, first_clear, reason, on_second_chance, ad_offered, refill_offered, type, booster, choice, can_afford, source, sink, item, placement, format, ready, earned, product, restored, segment, prize, via, trophy, full_clear, skipped, step, code, category, fatal, age_group.

**Event-scoped metrics (26 of 50):** attempt, moves, duration_s (unit: seconds), hearts_lost, hearts_left, hints, shields, hammers, revives, par_moves, moves_over_par, snakes, amount, balance, need, have, coins, cleared, total, day, total_days, frames, jank_pct, p95_raster_ms (unit: milliseconds), ad_value (unit: currency), delta_h. All are units "standard" except where a unit is given.

**User-scoped dimensions (5 of 25):** level_band, payer, vip, device_tier, audience.

Reminders: definitions apply only to data collected after they are created; a `(not set)` row usually means older events or older builds. New definitions take 24–48 h to show in Explorations. Explorations show **sums** of a metric, so for an average divide by the event count.

## Affected Files
- lib/services/analytics.dart, lib/services/firebase_services.dart, lib/services/ads_service.dart, lib/services/admob_service.dart, lib/services/store_service.dart, lib/services/time_guard.dart
- lib/features/gameplay/play_tracker.dart (new), lib/features/gameplay/game_bloc.dart, lib/features/gameplay/gameplay_route.dart
- lib/state/wallet_cubit.dart, ads_cubit.dart, iap_cubit.dart, streak_cubit.dart, wheel_cubit.dart, shop_cubit.dart, daily_cubit.dart, settings_cubit.dart; lib/features/rush/rush_cubit.dart; lib/features/meta/shop_route.dart, daily_route.dart
- lib/app/app.dart, lib/app/router.dart
- android/app/src/main/AndroidManifest.xml, ios/Runner/Info.plist
- test/analytics_test.dart (new)

## Acceptance (Firebase DebugView)
1. Add the Firebase config files (handoff/RELEASE_SETUP.md §1).
2. Android: `adb shell setprop debug.firebase.analytics.app com.snakesslither.snakes_slither`.
3. Fresh install: no events in DebugView until the age gate is passed, then `consent_result`, then the held `ftue_step` / `level_start` events.
4. Play L1 to a win: `level_start` (attempt 1) → `level_win` (level_id "1", stars "3", duration_s) → `coins_earn` (source level_clear).
5. On L2, bump three times: `out_of_hearts`, `ad_offer` (revive); No thanks → `level_fail` (reason declined).
6. Leave a level mid-way: `level_quit` (reason exit). Restart: `level_quit` (reason restart) + `level_start` (retry yes, attempt +1).
7. Shop: `ad_offer` (shop_free_coins); watch the ad → `ad_show` + `coins_earn` (shop_ad). Sandbox coin pack → `iap_start` → `purchase` (value, currency).
8. Settings → Share diagnostics off → no further events.
Automated: test/analytics_test.dart (context conversion, slot/tier vs level file, consent hold/drop, persisted attempts, win / quit / restart / out-of-hearts flows, not-enough-coins).

## Risks
- If AdMob is linked to Firebase, `ad_impression` is sent by the SDK. That is why the per-placement revenue uses the custom name `ad_revenue`, so nothing is counted twice.
- An app killed mid-level sends no `level_quit` (the event is sent when the screen closes). Use "last event of session" in Explorations for those.
- Events are held in memory before the age gate (max 200). If the app is killed before the gate, they are lost. That is acceptable, because those players never saw gameplay.

## Out of Scope / Open Questions
- Phase 5 of the analytics prompt (GA4 MCP so Claude can read reports): the owner must do this with their Google login.
- Server-side revenue validation in GA4 (the `purchase` event is sent only after `verifyPurchase` says valid).
- Open: should under-13 players send analytics at all? Currently they do (no ad ID, ad personalisation off, `audience = child`), which matches the Families policy for analytics SDKs. Confirm with the Data safety form.

## Implementation Notes
- 2026-11-05: Implemented as above. "Share diagnostics" now defaults to on (06 §5.6). All 896 app tests pass, and test/analytics_test.dart adds 10.
- 2026-12-22: Events, user properties and the under-13 setting are now held until Firebase has started, even when consent is already known; before this, a returning player's early events and the `language` / `device_tier` properties were lost. Test: test/analytics_test.dart.

## Change Request History
- 2026-11-05 | Created from the analytics starter prompt, adapted to Snakes Slither | Product analytics setup | user
- 2026-12-22 | Early events no longer lost for returning players (audit B2) | Firebase audit | user
- 2026-12-25 | `ad_show` counted interstitials that never showed; Rush skipped on the intro sent no `rush_end` (audit L1, L4) | Code audit | user
- 2026-12-26 | User property `language` removed; the game is English only | Product decision | user
