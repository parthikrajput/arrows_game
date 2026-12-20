Source docs: ../../SPLASH_AND_INSTANT_LAUNCH.md, phase_1/06_UI_UX_SCREENS.md, phase_1/07_FRONTEND_IMPLEMENTATION_AND_QA.md, design/moss_stone/ (approved Splash). Depends on: specs/ui/design-system-moss-stone.md, specs/ui/art-assets-moss-stone.md.

# Spec: Splash and Instant Launch ("Paper Garden" intro)

## Status
Approved

## Type
Improvement

## Goal
Keep the instant start (Home ready in 600 ms or less on a mid-tier phone) and give the launch the new light look: paper background, gold medallion, Pip waking up, game name and a gold loading bar.

## Current State
- Instant start is built: early engine start, system splash, first frame is Home, tap catcher, jank guard.
- The launch still uses the old dark "Jungle Dawn" look: dark green `#12301F`, leaves that open, sun rays, letters that pop in, a tagline.
- The new Splash is approved: `design/moss_stone/screens/splash.webp`.
- The shared launch standard says no loading screen may make the player wait. The approved Splash has a loading bar. Section 5 keeps both: the bar is part of the animation and never adds waiting time.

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
  - `windowSplashScreenAnimatedIcon`: `@drawable/splash_mark` (vector on API 23–30, AVD on API 31+). Duration <= 700 ms.
  - `postSplashScreenTheme`: `@style/Theme.Game.Normal` with identical window background color.
- **Early Engine Boot (`GameApp.kt`):**
  - Flutter engine is spawned in `Application.onCreate` before `MainActivity` creation.
  - Dart entrypoint executed immediately, passing startup flags in `args`: `tier`, `animatorScale`, `processStartUptimeMs`, `engineStartUptimeMs`.
  - Cached in `FlutterEngineCache` with key `"main"`.
- **Splash Coordination (`MainActivity.kt`):**
  - Calls `installSplashScreen()`. Holds system splash via `setKeepOnScreenCondition` until Flutter reports `flutterUiShown == true` (or safety cap of 4,000 ms triggers `W-PERF-004`).
  - Calls `reportFullyDrawn()` when the first Flutter frame renders.
- **Invisible Handoff (`SplashExit.kt`):**
  - On API 31+, fades out system splash over 120 ms while applying a 12 px GPU blur to the native icon, smoothly dissolving into Flutter frame 0.

### 3. Native Animated Vector Drawable (AVD)
- Canvas: 288x288 dp viewport, artwork contained within the central 192 dp circle.
- Picture: Pip's coil and head in flat emerald (`#1F8050`, `#0D5634`), cream belly (`#F8F5EA`), amber eyes (`#D99A1C`), inside a gold ring (`#C9973F`). At most 6 colours. No hat. The outer shape does not move.
- Timeline (<= 600 ms):
  - 0–200 ms: Eyelids open via path morph.
  - 200–380 ms: Tongue flicks out and back.
  - 300–600 ms: A soft light passes once along the gold ring.
- The rest pose (eyes open, tongue in) has the same place and size as the medallion in Flutter frame 0. Android always puts the system splash mark in the centre of the screen, so frame 0 shows the medallion in the centre too. It then moves up to its final place.

### 4. Flutter Startup Pipeline (`main()`)
1. **Pre-`runApp` (strictly <= 50 ms):**
   - Parse `LaunchInfo` from arguments.
   - Install buffered error hooks (`AppLogger.installBufferedHooks`).
   - Spawn `Firebase.initializeApp()` without awaiting.
   - Initialize Hive and open ONLY Home-essential boxes (`settings`, `progress`, `wallet`).
   - Resolve `IntroPlan` and execute `runApp(GameApp(intro: intro))`.
2. **Deferred Work Post-Frame 1:**
   - *Stage A (Light, post-frame callback):* Attach Crashlytics to buffered errors; activate cached Remote Config values; listen to IAP purchase stream; record `StartupTrace`.
   - *Stage B (Heavy, runs after intro completes or at 1,500 ms):* UMP consent update; MobileAds initialization and ad preload; Remote Config background fetch (applies next session); Home audio and music preload; silent `games_services` sign-in; next-level data prefetch.

### 5. Intro: "Paper Garden"
The class keeps its name (`JungleDawnIntro`) so the routes and tests do not change.

**Layout (390 × 844 dp)**
| Part | Place | Details |
|---|---|---|
| Paper | full screen | `paper` colour + paper picture + corner ferns |
| Medallion | 300 × 259 at (45, 148) | Gold ring with laurel leaves |
| Pip | 197 × 217 at (96, 150) | `rise` clip: wakes and lifts his head |
| Game name | 270 × 97 at (60, 436) | Picture. Spoken label "Snakes Slither" |
| Loading bar | 184 × 15 at (103, 762) | Track `#5E431A` to `#86642D`, fill `kProgress`, corner 8 |
| "LOADING..." | centred, y 785 | Serif 13 / 18, `bronze`, translated |

No tagline, no leaves in front, no sun rays, no other decoration.

**Modes**
| Mode | When | Length |
|---|---|---|
| Full | First start ever, and first cold start of each day | 1,200 ms |
| Short | Other cold starts on the same day | 450 ms |
| Fade | Reduce Motion | 150 ms |

**Full mode timeline**
| Track | Time | What happens |
|---|---|---|
| `medal` | 0–250 ms | Medallion moves from the screen centre up to its final place and grows to full size; the flat mark fades into the picture in the first 120 ms |
| `rise` | 0–900 ms | Pip lifts his head (the clip is played faster to fit) |
| `title` | 150–500 ms | Game name fades in and moves up 8 dp |
| `bar` | 100–1,000 ms | The bar fills from 0 to 100% |
| `dots` | 100–1,000 ms | Dots after "LOADING" change every 300 ms |
| `leave` | 1,000–1,200 ms | Medallion, name and bar fade; Home's Pip, tiles and PLAY NOW fade in on the same paper |

- **Short:** medallion and name are already in place, the bar fills in 300 ms, then the 150 ms change to Home. Pip shows his still picture.
- **Fade:** still picture, then a 150 ms change to Home. No moving bar.
- One light haptic when PLAY NOW appears. No sound is needed.

**Pictures for frame 0:** decoding of `paper`, `medallion`, `still_rise` and `title` starts right after `runApp`. Frame 0 uses the flat paper colour and the flat mark (drawn in code), so it never waits for a picture. Each picture fades in when it is ready.

**The loading bar**
- It follows the animation clock only. It does not measure real loading.
- Home is already built and can be tapped under it. The bar never makes the intro longer. If loading is slow, the system splash stays, not the bar.
- If the intro is skipped, the bar jumps to full and fades.

**First run:** the same full intro, then the Age Gate card comes up from the bottom in place of Home's buttons.

### 6. Interactive Tap Catcher & Skip Mechanics
- `IntroTapCatcher` covers the viewport while the intro runs:
  - Any tap during the intro calls `intro.skip()`, accelerating the animation to its conclusion within 120 ms.
  - If a tap lands within the **final bounding rectangle** of the Play button, it immediately registers and launches the next level without losing the user's action.
  - Android Back button during intro accelerates to end state rather than exiting the application.

### 7. Jank Guard
- `SchedulerBinding.instance.addTimingsCallback` inspects the first 5 frames of the intro.
- If any frame takes > 50 ms total span, the intro immediately aborts into skip mode (settles within 120 ms) and logs warning `W-PERF-005` with device tier and frame timings.

### 8. Splash QA Checklist
All items initialized with status **"Not run"**:
- SPL-01: Cold start from launcher displays system splash immediately with zero white/black flashes.
- SPL-02: Cold start TTID measured within budgets across low, mid, and high reference devices.
- SPL-03: Warm and hot starts restore Home in <= 300 ms without replaying intro.
- SPL-04: In frame 0 the medallion is within 1 dp and 2% size of the system splash mark, on the same paper colour.
- SPL-05: Native splash handoff executes 120 ms fade with GPU blur on API 31+.
- SPL-06: The full intro follows the timeline and ends exactly on the Home layout.
- SPL-07: Second cold start of the day plays the 450 ms short intro with Pip's still picture.
- SPL-08: Tapping Play button at 100 ms, 300 ms, or 600 ms launches the level without lost taps.
- SPL-09: Tapping elsewhere or pressing Back skips intro in <= 120 ms without exiting app.
- SPL-10: First run ends intro on Age Gate; UMP consent form displays only after Age Gate submission.
- SPL-11: OS "Remove animations" or in-game Reduce Motion triggers 150 ms fade mode.
- SPL-12: Airplane mode cold start matches online launch timings.
- SPL-13: Logcat verifies Remote Config fetch, ads, audio, and leaderboards defer past frame 1.
- SPL-14: Low-tier intro achieves 60 fps with jank < 1%; if the `rise` clip cannot keep up, the still picture is used.
- SPL-15: 120 Hz displays render intro at 120 fps with identical total duration.
- SPL-16: Simulated startup delay triggers jank guard skip and logs `W-PERF-005`.
- SPL-17: Backgrounding app at 300 ms and resuming immediately jumps to Home end state.
- SPL-18: Rotating or resizing during intro completes intro and relayouts Home.
- SPL-19: Corrupt save file restores backup and displays notification after intro completes.
- SPL-20: Exceptions thrown in first 200 ms are buffered and transmitted to Crashlytics.
- SPL-21: Status and navigation bar icons are dark from the first pixel to Home, with no change.
- SPL-22: Photosensitivity review confirms zero regions flashing > 3 times per second.
- SPL-23: The word "LOADING" shows correctly in Gujarati and Hindi.
- SPL-24: The intro and its pictures are removed after it ends.
- SPL-25: With the loading bar on, time to a usable Home is the same as with it off (within 20 ms).
- SPL-26: A phone in dark mode shows the same light splash, with no dark flash.

## Affected Files
- `android/app/src/main/res/values/` colours and splash theme (`splash_bg`, dark status bar icons), and `values-night` if present (same light values)
- `android/app/src/main/res/drawable/splash_mark.xml`, `drawable-v31/splash_mark.xml`
- `ios/Runner/Base.lproj/LaunchScreen.storyboard`
- `lib/ui/intro/jungle_dawn.dart`
- `lib/l10n/app_en.arb`, `app_gu.arb`, `app_hi.arb` ("Loading")
- `test/intro_test.dart`
- No change: `GameApp.kt`, `MainActivity.kt`, `SplashExit.kt`, tap catcher, jank guard

## Design
- Screens affected: Splash, the change to Home, and the Age Gate on first run.
- Reference: `design/moss_stone/screens/splash.webp`, `design/moss_stone/canvas/Main.dc.html`.
- Platform differences: iOS has a still launch screen (no moving mark). Android 12 and later has the animated mark.

## Risks
- The `rise` clip may not be decoded in time. Show the still picture until it is. Never wait for it.
- A 1,200 ms bar is short. Players may not notice it. Making it longer would break the launch standard.
- The system splash mark is flat and the medallion is detailed. The 120 ms fade must hide the difference.

## Open Questions
1. **Loading bar.** This spec treats it as part of the animation (see section 5). Is that fine?
2. `SPLASH_AND_INSTANT_LAUNCH.md` §7 (shared by all four games) still describes the old dark intro for this game. Update it when this spec is approved?

## Implementation Notes
- 2026-11-01: Done: GameApp.kt starts the engine and Dart in Application.onCreate with tier and start time args; MainActivity installs the SplashScreen API splash (splash_bg #12301F, splash_mark), holds it until Flutter's first frame (4 s cap), reportFullyDrawn, SplashExit 120 ms fade with blur on API 31+; Flutter "Jungle Dawn" intro (lib/ui/intro/jungle_dawn.dart): full / short / fade modes, tap catcher letting Play through, Back and other taps skip in ≤120 ms, jank guard (W-PERF-005), cold-start TTID check (W-PERF-004), system bar style switch.
- Verified: flutter build apk --debug succeeds. Pending: device QA SPL-01…24.
- 2026-11-05: Animated splash mark for API 31+ (android/app/src/main/res/drawable-v31/splash_mark.xml): eyelids open by path morph 0–200 ms, tongue flick 200–380 ms, leaf hat tilt 0° → −8° → 0° at 300–600 ms; ends on the rest pose in drawable/splash_mark.xml (API 23–30). The coil never moves. Deviation: the hat now uses the light leaf green #9CCC65 (was #43A047) so the mark stays within 6 colours after adding the red tongue; the static mark was changed to match. Tongue flicks downward (scaleY) because Pip faces the viewer. flutter build apk --debug succeeds; the animation itself still needs a look on an Android 12+ device.
- 2026-12-20: Paper splash done: flat mark in the Android splash, the same mark in Flutter frame 0, then medallion, Pip, name and loading bar. iOS launch screen uses the paper colour.
- 2026-12-20: Not done: first run with the Age Gate. Not checked: Android build and the mark on a real phone (no Android SDK here). Status stays Approved.

## Change Request History

- 2026-10-31 | Reviewed and approved; file paths moved from apps/snakes_slither/ to the app root; current state recorded | Spec sync before implementation | user
- 2026-12-20 | Launch look changed from dark "Jungle Dawn" to the light paper Splash with medallion, Pip and loading bar; speed limits unchanged; status back to Draft | New approved design | user
