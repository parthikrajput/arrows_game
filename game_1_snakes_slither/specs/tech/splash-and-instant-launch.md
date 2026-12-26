Source docs: ../../SPLASH_AND_INSTANT_LAUNCH.md, phase_1/06_UI_UX_SCREENS.md, phase_1/07_FRONTEND_IMPLEMENTATION_AND_QA.md, design/moss_stone/ (approved Splash). Depends on: specs/ui/design-system-moss-stone.md, specs/ui/art-assets-moss-stone.md.

# Spec: Splash and Instant Launch ("Paper Garden" intro)

## Status
Implemented

## Type
Improvement

## Goal
Keep the instant start (Home ready in 600 ms or less on a mid-tier phone) and give the launch the new light look: clean paper, a gold medal that appears, Pip lifting his head, the game name arriving letter by letter, and Pip moving from the medal to his stone on Home.

## Current State
- Instant start is built: early engine start, system splash, first frame is Home, tap catcher, jank guard.
- The app has the first paper Splash: a flat Pip mark (Android splash and Flutter frame 0), then medallion, Pip, name and loading bar in 1,200 ms, then a fade to Home.
- The new animation is drawn on the design canvas: boards "Splash" and "Splash steps" at https://claude.ai/artifact/7NBDLfze8faA8swLcQkuDw. The flat mark at the start was removed there on request.
- The shared launch standard says no loading screen may make the player wait. Section 5 keeps that: Home can be tapped from the first frame and the bar never adds waiting time.

## Proposed Change
Implement the native startup components, early engine initialization, and the "Paper Garden" intro:

### 1. Launch Budgets
| Metric | Low Tier (Redmi 9A, 2 GB) | Mid Tier (Galaxy A14 / Redmi Note 12) | High Tier (Pixel 8 / Galaxy S23) |
|---|---|---|---|
| Tap to First Pixels (System Splash) | System-drawn, immediate | Immediate | Immediate |
| **Cold Start to Home First Frame (TTID)** | **<= 1,200 ms** | **<= 600 ms** | **<= 400 ms** |
| Time to Interactive (TTFD) | = TTID (Home interactive on frame 1) | = TTID | = TTID |
| Warm Start | <= 300 ms | <= 200 ms | <= 150 ms |
| Hot Start | <= 100 ms | <= 100 ms | <= 100 ms |
| Work Before `runApp` (Dart) | <= 80 ms | <= 50 ms | <= 30 ms |
| Interactive Delay from Intro | **0 ms** | **0 ms** | **0 ms** |
| Intro Frame Rate | 60 fps, jank < 1% | 60 fps (90/120 Hz if available) | 120 fps |
| Alarm Threshold | TTID > 1,500 ms -> `W-PERF-004` | > 1,000 ms -> `W-PERF-004` | > 800 ms -> `W-PERF-004` |

### 2. Native Android Launch Architecture (Kotlin)
- **Dependencies:** `androidx.core:core-splashscreen:1.0.1`.
- **System Theme:**
  - `windowSplashScreenBackground`: `@color/splash_bg` (`#FFF3F1E9`, `paper`).
  - `windowSplashScreenAnimatedIcon`: `@drawable/splash_medal`, the intro's gold ring with Pip's first `rise` frame, 210 dp wide in the middle of the 288 dp icon area (the ring fits Android's 192 dp crop circle).
  - `postSplashScreenTheme`: `@style/Theme.Game.Normal` with identical window background color.
- **Early Engine Boot (`GameApp.kt`):**
  - Flutter engine is spawned in `Application.onCreate` before `MainActivity` creation.
  - Dart entrypoint executed immediately, passing startup flags in `args`: `tier`, `screenHeightPx`, `processStartUptimeMs`, `processStartEpochMs`, `engineStartUptimeMs`.
  - Cached in `FlutterEngineCache` with key `"main"`.
- **Splash Coordination (`MainActivity.kt`):**
  - Calls `installSplashScreen()`. Holds system splash via `setKeepOnScreenCondition` until Flutter reports `flutterUiShown == true` (or safety cap of 4,000 ms triggers `W-PERF-004`).
  - Calls `reportFullyDrawn()` when the first Flutter frame renders.
- **Invisible Handoff (`SplashExit.kt`):**
  - On API 31+, fades out system splash over 120 ms. The medal is in the same place on both sides, so only the paper picture and leaves fade in. No blur is needed. When the fade starts, `MainActivity` sends `uiShown` to Dart; the intro waits for it plus 120 ms (3 s at most).

### 3. System splash picture
- The system splash shows only the paper colour `#F3F1E9`. No logo, no icon, no moving mark.
- `drawable-nodpi/splash_medal.webp`: 1,152 × 1,152 px, made from `ring.webp` and frame 0 of `rise_sheet.webp`. Make it again if either picture changes.
- `drawable/splash_mark.xml` and `drawable-v31/splash_mark.xml` are deleted.

### 4. Flutter Startup Pipeline (`main()`)
1. **Pre-`runApp` (strictly <= 50 ms):**
   - Parse `LaunchInfo` from arguments.
   - Install buffered error hooks (`AppLogger.installBufferedHooks`).
   - Spawn `Firebase.initializeApp()` without awaiting.
   - Initialize Hive and open ONLY Home-essential boxes (`settings`, `progress`, `wallet`).
   - Resolve `IntroPlan` and execute `runApp(GameApp(intro: intro))`.
2. **Deferred Work Post-Frame 1:**
   - *Stage A (Light, post-frame callback):* Attach Crashlytics to buffered errors; activate cached Remote Config values; listen to IAP purchase stream; record `StartupTrace`.
   - *Stage B (Heavy, runs after intro completes or at 2,800 ms, so heavy work never starts during the intro):* UMP consent update; MobileAds initialization and ad preload; Remote Config background fetch (applies next session); Home audio and music preload; silent `games_services` sign-in; next-level data prefetch.

### 5. Intro: "Paper Garden"
The class keeps its name (`JungleDawnIntro`) so the routes and tests do not change.

**Layout at 1,900 ms (390 × 844 dp)**
| Part | Place | Details |
|---|---|---|
| Paper | full screen | `paper` colour + paper picture + corner leaves |
| Medal | 300 × 259 at (45, 148) | Two pictures: ring, and laurel leaves |
| Pip | 197 × 217 at (96.5, 150) | Wakes and lifts his head |
| Game name | 270 × 97 at (60, 436) | 12 letter pictures. Spoken label "Snakes Slither" once |
| Loading bar | 184 × 15 at (103, 762) | Track `#5E431A` to `#86642D`, fill `kProgress`, corner 8 |
| "LOADING..." | centred, y 785 | Serif 13 / 18, `bronze`, translated |

No tagline, no flat logo, no leaves in front, no sun rays.

**Modes**
| Mode | When | Length |
|---|---|---|
| Full | Every cold start (on first run, after the Age Gate is answered) | 2,620 ms |
| Short | Only when the full intro's pictures are not ready within 300 ms | 450 ms |
| Fade | Reduce Motion | 150 ms |

**Full mode timeline** (times in ms; "pop" = goes a little past the end and comes back)
| Track | Time | What happens |
|---|---|---|
| `paper` | 0 | Paper picture is there from the first frame; no fade over the medal |
| `medal` | 40–560 | Medal and Pip together: from the system splash position (210 dp wide, middle of the whole screen) to their place, pop |
| `laurel` | 380–860 | Laurel leaves grow from bottom to top |
| `rise` | 250–1,250 | Pip lifts his head, 20 frames |
| `ringLight` | 520–1,240 | A light runs once round the gold ring |
| `snake` | 620–1,260 | S N A K E: each letter fades in, moves up 26 dp, size 80% to 100%, pop, 340 ms each, 75 ms apart |
| `slither` | 960–1,512 | S L I T H E R: each letter comes from 9 dp left and goes up 7 dp, down 4 dp, then rests, like a snake; 300 ms each, 42 ms apart |
| `glow` | 1,000–1,300 | Warm gold glow behind the medal grows, then stays at 55% |
| `sparkle` | 1,180–1,970 | 4 gold sparkles, one after another, 430 ms each |
| `shine` | 1,340–1,860 | One light passes over the name from left to right |
| `bar` | 180–420 in, 380–1,950 fill | Bar fades in and fills: 4% to 62% at 1,200, then to 100% |
| `dots` | 180–2,000 | Dots after "LOADING" blink, 900 ms loop |
| `leave` | 2,000–2,260 | Medal grows to 107% and fades; name moves up 14 dp and fades |
| `pipHome` | 2,000–2,480 | The same Pip moves from the medal to his place on Home: 197 × 217 at (96.5, 150) to 270 × 297.5 at (59.8, 307) |
| `stone` | 2,050–2,460 | Home's stone, ferns and glow come up 36 dp |
| `button` | 1,990–2,330, label 2,200–2,400 | Loading bar grows into the PLAY NOW button (244 × 66 at (73, 718)), then its words fade in |
| `top` | 2,120–2,420 | Level and coin pills come down 18 dp |
| `tiles` | 2,160–2,620 | Left tiles come from the left, right tiles from the right, 40 dp, 70 ms apart, 320 ms each |

- **Short:** medal, laurel, name and still Pip are already in place, the bar fills in 300 ms, then a 150 ms fade to Home.
- **Fade:** the still picture, then a 150 ms change to Home. No moving parts.
- One light haptic when PLAY NOW is ready. No sound is needed.
- Only transforms and opacity move. The ring light, the shine and the glow are ready-made pictures or gradients with a mask, with no blur while moving.
- Low tier and Battery Saver: Pip's still picture, and no `ringLight`, `sparkle` or `glow`. All other times stay the same.

**Pip is one picture all the way.** The intro draws Pip on top, and Home's own Pip and stone stay hidden until the intro ends. At the end both are in the same place, so the change cannot be seen. After that Home's `idle` clip starts from its first frame.

**Pictures for frame 0:** frame 0 shows the medal exactly where the system splash drew it. Decoding of all intro pictures starts in `main()`, before `runApp`. Once the app is on screen the medal waits at most 300 ms for its pictures; after that the intro runs in Short mode.

**The loading bar**
- It follows the animation clock only. It does not measure real loading.
- Home is already built and can be tapped under it. The bar never makes the intro longer. If loading is slow, the system splash stays, not the bar.
- If the intro is skipped, everything goes to its end place on Home within 120 ms.

**First run:** the Age Gate comes first, on its own, with no intro behind it. The full intro plays once the Age Gate is answered and Home appears.

### 6. Interactive Tap Catcher & Skip Mechanics
- `IntroTapCatcher` covers the viewport while the intro runs:
  - Any tap during the intro calls `intro.skip()`, accelerating the animation to its conclusion within 120 ms.
  - If a tap lands within the **final bounding rectangle** of the Play button (also while only the loading bar is shown there), it immediately registers and launches the next level without losing the user's action.
  - Android Back button during intro accelerates to end state rather than exiting the application.

### 7. Jank Guard
- `SchedulerBinding.instance.addTimingsCallback` inspects the first 5 frames of the intro.
- If any frame takes > 100 ms total span, the intro immediately aborts into skip mode (settles within 120 ms) and logs warning `W-PERF-005` with device tier and frame timings.

### 8. Splash QA Checklist
All items initialized with status **"Not run"**:
- SPL-01: Cold start from launcher displays system splash immediately with zero white/black flashes.
- SPL-02: Cold start TTID measured within budgets across low, mid, and high reference devices.
- SPL-03: Warm and hot starts restore Home in <= 300 ms without replaying intro.
- SPL-04: From the first pixel the gold medal is seen in the middle on the paper colour, and it does not jump, double or disappear when the intro takes over.
- SPL-05: Native splash handoff fades in 120 ms with no visible change on API 31+.
- SPL-06: The full intro follows the timeline and ends exactly on the Home layout.
- SPL-07: Every cold start plays the full intro, also several on the same day; the 450 ms short intro only appears when the pictures miss the 300 ms limit.
- SPL-08: Tapping Play button at 100 ms, 600 ms, 1,500 ms, or 2,200 ms launches the level without lost taps.
- SPL-09: Tapping elsewhere or pressing Back skips intro in <= 120 ms without exiting app.
- SPL-10: First run shows the Age Gate with no intro behind it; after it is answered the full intro plays onto Home; UMP consent form displays only after Age Gate submission.
- SPL-11: OS "Remove animations" or in-game Reduce Motion triggers 150 ms fade mode.
- SPL-12: Airplane mode cold start matches online launch timings.
- SPL-13: Logcat verifies Remote Config fetch, ads, audio, and leaderboards defer past frame 1.
- SPL-14: Low-tier intro achieves 60 fps with jank < 1%, with Pip's still picture.
- SPL-15: 120 Hz displays render intro at 120 fps with identical total duration.
- SPL-16: Simulated startup delay triggers jank guard skip and logs `W-PERF-005`.
- SPL-17: Backgrounding app at 300 ms or 2,200 ms and resuming immediately jumps to Home end state.
- SPL-18: Rotating or resizing during intro completes intro and relayouts Home.
- SPL-19: Corrupt save file restores backup and displays notification after intro completes.
- SPL-20: Exceptions thrown in first 200 ms are buffered and transmitted to Crashlytics.
- SPL-21: Status and navigation bar icons are dark from the first pixel to Home, with no change.
- SPL-22: Photosensitivity review confirms zero regions flashing > 3 times per second.
- SPL-23: Retired (the game is English only).
- SPL-24: The intro and its pictures are removed after it ends.
- SPL-25: With the loading bar on, time to a usable Home is the same as with it off (within 20 ms).
- SPL-26: A phone in dark mode shows the same light splash, with no dark flash.
- SPL-27: When the intro ends, Pip, the stone and PLAY NOW do not jump by even 1 dp.
- SPL-28: A screen reader says "Snakes Slither" once, not letter by letter.
- SPL-29: The layout and the move to Home are right at 360, 390 and 430 dp width and on a tablet.

## Affected Files
- `android/app/src/main/res/values/` colours and splash theme (`splash_bg`, dark status bar icons), and `values-night` if present (same light values)
- `android/app/src/main/res/drawable/splash_empty.xml` (new); `drawable/splash_mark.xml` and `drawable-v31/splash_mark.xml` (deleted)
- `ios/Runner/Base.lproj/LaunchScreen.storyboard` (no picture)
- `lib/ui/intro/jungle_dawn.dart` (new timeline; the flat mark in code is removed)
- `lib/ui/screens/home_screen.dart` (a way to hide Pip, stone and tiles while the intro draws them)
- `lib/app/app.dart` (start time of heavy work)
- `assets/images/hero/splash/`: new pictures, see the list below
- `lib/l10n/app_en.arb` ("Loading")
- `test/intro_test.dart`
- `SplashExit.kt` (no blur)
- No change: `GameApp.kt`, `MainActivity.kt`, tap catcher, jank guard

**New pictures** (`assets/images/hero/splash/`, about 0.5 MB together, cut from the approved art)
| File | Size | Use |
|---|---|---|
| `ring.webp` | 1000 × 862 | Medal without the leaves |
| `laurel.webp` | 1000 × 862 | Laurel leaves only, same frame |
| `ring_mask.webp` | 500 × 431 | Shape of the ring for the moving light |
| `rise_sheet.webp` | 1760 × 1548, 5 × 4 frames | Pip lifting his head. Frames follow the intro clock, so skipping works |
| `s1 n1 a1 k1 e1`, `s2 l2 i2 t2 h2 e2 r2` `.webp` | one letter each | Letters of SNAKE and SLITHER |

`title.webp` stays: it is the mask for `shine` and the picture for Short and Fade. `medallion.webp` stays for Short and Fade.

## Design
- Screens affected: Splash, the change to Home, and the Age Gate on first run.
- Reference: canvas boards "Splash" (plays in a 6 second loop) and "Splash steps" (8 pictures with times). `design/moss_stone/screens/splash.webp` is still right for the look at 1,900 ms.
- Platform: Android only for now (iOS is not being worked on).

## Risks
- 2,620 ms is longer than the 1,200 ms of the shared launch standard. Home can still be tapped from the first frame, but the full animation now plays on every cold start, so a player who does not tap waits 2.6 seconds for PLAY NOW each time.
- Many pictures at the start can be slow on a 2 GB phone. The new files are about 0.5 MB. Measure decoding on the Low tier device.
- Reopening after Back also shows the system splash, so the medal is seen for about 0.4 s before Home.

## Open Questions
1. **2,620 ms, every cold start.** Decided 2026-12-25 (was once a day). Watch whether players find it long; a tap skips it.
2. `SPLASH_AND_INSTANT_LAUNCH.md` §7 is shared by all four games. It has a note that points here; its text for the other games is not changed.

## Implementation Notes
- 2026-12-26: Medal in the system splash (`splash_medal.webp`, `splash_empty.xml` removed). The intro starts from `uiShown`, and Stage B counts its 2,800 ms from there too. The screen height comes from Android because Flutter has no display details this early. After a cloud restore the app tree is built again; `alreadyPlayed` stops a second intro. Checked on a V2117 profile build by screen recording: restart, first run with a cloud restore (one intro), and reopening after Back (splash about 0.4 s).
- 2026-12-26: The intro's pictures now start decoding in `main()` (`warmUpIntroArt()` in lib/ui/intro/jungle_dawn.dart), while the system splash is up. Before this they started when the intro was built and missed the 300 ms limit on a fresh start, so Short ran instead of Full. Checked on a V2117 profile build: two screen-recorded cold starts both played the full intro (medal, letters, Pip to his stone, bar into PLAY NOW) with no jank-guard skip.
- 2026-12-26: Jank guard limit raised from 50 to 100 ms in `_jankGuard` (lib/ui/intro/jungle_dawn.dart). On a V2117 (high tier) profile build the first intro frames took 52–53 ms, so the guard skipped the intro on every start.
- 2026-12-25: Full intro on every cold start: `_introMode()` in lib/app/app.dart returns Full (Fade with Reduce Motion) and the `intro.lastDay` save key is no longer read or written. On first run `JungleDawnIntro` is left out until the Age Gate is answered, then it plays onto Home. `flutter test test/intro_test.dart test/audit_medium_test.dart` passes. Not checked yet on a phone.
- 2026-12-21: New full intro built in lib/ui/intro/jungle_dawn.dart (`_FullScene`), Home parts come in through lib/ui/intro/intro_stage.dart (`IntroEntrance`). Pip and the bar end on Home's real Pip and PLAY NOW, measured on screen, so they land in place at any screen size. Pictures in assets/images/hero/splash/ (0.5 MB). System splash is plain paper on Android (`splash_empty`) and iOS (no LaunchImage); `SplashExit.kt` has no blur. Sign-in, services and ads start when the intro ends, at most 2,800 ms.
- Deviation: `ring_mask.webp` is not shipped; the ring light is a sweep-gradient stroke drawn on the ring band in code. Short and Fade use `medallion.webp` and `title.webp` as before.
- Not checked: the Android build on a real phone, and SPL-14 (60 fps on a Low tier phone).
- 2026-11-01: Done: GameApp.kt starts the engine and Dart in Application.onCreate with tier and start time args; MainActivity installs the SplashScreen API splash (splash_bg #12301F, splash_mark), holds it until Flutter's first frame (4 s cap), reportFullyDrawn, SplashExit 120 ms fade with blur on API 31+; Flutter "Jungle Dawn" intro (lib/ui/intro/jungle_dawn.dart): full / short / fade modes, tap catcher letting Play through, Back and other taps skip in ≤120 ms, jank guard (W-PERF-005), cold-start TTID check (W-PERF-004), system bar style switch.
- Verified: flutter build apk --debug succeeds. Pending: device QA SPL-01…24.
- 2026-11-05: Animated splash mark for API 31+ (android/app/src/main/res/drawable-v31/splash_mark.xml): eyelids open by path morph 0–200 ms, tongue flick 200–380 ms, leaf hat tilt 0° → −8° → 0° at 300–600 ms; ends on the rest pose in drawable/splash_mark.xml (API 23–30). The coil never moves. Deviation: the hat now uses the light leaf green #9CCC65 (was #43A047) so the mark stays within 6 colours after adding the red tongue; the static mark was changed to match. Tongue flicks downward (scaleY) because Pip faces the viewer. flutter build apk --debug succeeds; the animation itself still needs a look on an Android 12+ device.
- 2026-12-20: Paper splash done: flat mark in the Android splash, the same mark in Flutter frame 0, then medallion, Pip, name and loading bar. iOS launch screen uses the paper colour.
- 2026-12-20: Not done: first run with the Age Gate. Not checked: Android build and the mark on a real phone (no Android SDK here). Status stays Approved.
- 2026-12-21: Paper Garden 2,620 ms intro and plain-paper system splash implemented: `splash_empty.xml` added, `splash_mark.xml` deleted, `SplashExit.kt` blur removed, iOS `LaunchScreen.storyboard` cleared to plain paper, Stage B heavy work deferred until intro end or 2,800 ms (`app.dart`), `JungleDawnIntro` updated (`_FlatMark` removed, 2,620 ms timeline, `lowTier` mode), `flutter analyze` clean and `test/intro_test.dart` passing.
- Deviations / Pending: cut-up `assets/images/hero/splash/` assets (`ring.webp`, `laurel.webp`, `ring_mask.webp`, `rise_sheet.webp`, 12 letter `.webp`s) are not yet in the repo, so `medallion.webp`, `halo.webp`, `title.webp` and `PipPose.rise` are used; `home_screen.dart` does not hide its underlying Pip/stone/tiles during the intro; device QA `SPL-01..29` pending.

## Change Request History

- 2026-10-31 | Reviewed and approved; file paths moved from apps/snakes_slither/ to the app root; current state recorded | Spec sync before implementation | user
- 2026-12-20 | Launch look changed from dark "Jungle Dawn" to the light paper Splash with medallion, Pip and loading bar; speed limits unchanged; status back to Draft | New approved design | user
- 2026-12-20 | New full animation (2,620 ms): medal, laurel, letters one by one, Pip and the loading bar move into Home. The flat logo at the start is removed, also from the system splash. Heavy start work moves from 1,500 to 2,800 ms. Status back to Draft | New splash design on the canvas; user did not like the flat logo | user
- 2026-12-21 | Status Implemented after the code was built | User asked to apply the spec | user
- 2026-12-25 | Full intro on every cold start instead of once a day; on first run the Age Gate comes first and the intro plays after it | Player should see the intro on each start | user
- 2026-12-26 | Jank guard limit 50 ms to 100 ms | The guard skipped the intro on every start on a high-tier phone (start-up frames 52–53 ms) | user
- 2026-12-26 | Intro pictures decode from `main()`, before the first frame | The full intro fell back to Short on every fresh start because its pictures were not ready in 300 ms | user
- 2026-12-26 | System splash shows the medal instead of plain paper, and the intro continues from it; the intro never plays twice in one session | The plain paper looked like an empty white screen; a cloud restore replayed the intro on first run | user
- 2026-12-26 | Hindi and Gujarati removed; the game is English only | Product decision | user
