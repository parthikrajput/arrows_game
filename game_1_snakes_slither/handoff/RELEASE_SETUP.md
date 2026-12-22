# Release setup (Phase 1)

The code is ready for each item below. The only thing missing is a key, a file or a console step that the owner of the store and Firebase accounts has to do. Until then the app runs with test ads, launch economy defaults and local logs only.

## 1. Firebase (Analytics, Crashlytics, Remote Config)
1. Create the Firebase project and add the Android app (`com.snakesslither.snakes_slither`) and the iOS app.
2. Put `google-services.json` in `android/app/`. The Gradle build then turns on the Google Services and Crashlytics plugins automatically.
3. Put `GoogleService-Info.plist` in `ios/Runner/` (add it to the Runner target in Xcode).
4. Online Ranks (Firestore `leaderboard`): turn on **Anonymous** sign-in under Authentication, create Firestore, then `firebase deploy --only firestore:rules`. Players under 13 never sign in or appear in it.
5. Remote Config: create the keys in `lib/services/remote_config.dart` (`RemoteValues.defaults`). Their defaults are the 04 §13 launch values. List values (`gift_coins_tiers`, `rush_snakes_by_tier`) are JSON strings such as `[150,180,210,250,300]`. A fetched value takes effect on the **next** launch.
6. `levelOverrides`: comma-separated level numbers, e.g. `42,77`. Each listed level is replaced by the same-numbered level in `assets/levels/phase_1_alt.json` (validated in CI).
7. Crashlytics alerts (velocity + crash-free) go to the team channel (LOG-22).

"Share diagnostics" in Settings controls Crashlytics and Analytics collection. When it is off, nothing is uploaded.

## 1a. GA4 analytics
1. Register the custom definitions in specs/tech/analytics.md ("GA4 Custom Definitions Checklist") **before launch**, because nothing is back-filled.
2. Link AdMob to the Firebase project (AdMob → Settings → Linked services) so total ad revenue arrives as `ad_impression`. The app's own `ad_revenue` event splits it by placement.
3. Link Google Play / App Store Connect in Firebase for purchase validation in revenue reports.
4. Check the events in DebugView (spec "Acceptance").
5. Optional: GA4 MCP so Claude can run reports (analytics prompt, Phase 5). It needs your Google login, so run it yourself.

## 2. Build-time IDs (`--dart-define`)
| Key | What |
|---|---|
| `ADMOB_BANNER_ANDROID` / `_IOS`, `ADMOB_INTERSTITIAL_ANDROID` / `_IOS`, `ADMOB_REWARDED_ANDROID` / `_IOS` | AdMob ad unit ids (test ids are the default) |
| `-PadmobAppId=…` (Gradle) and `GADApplicationIdentifier` (iOS Info.plist) | AdMob app id |
| `LB_LEVEL`, `LB_STARS`, `LB_STREAK` | Play Games / Game Center leaderboard ids |
| `VERIFY_PURCHASE_URL` | URL of the deployed `verifyPurchase` function |

## 3. Purchase verification
1. App Check (required, or every purchase waits forever): in the Firebase console register the Android app with **Play Integrity** (add the SHA-256 of the Play signing key) and the iOS app with **DeviceCheck** (upload its .p8 key). Debug builds print a debug token in the device log; add it under App Check → Manage debug tokens.
2. `functions/`: set `PLAY_PACKAGE_NAME`, `APPLE_KEY_ID`, `APPLE_ISSUER_ID`, `APPLE_BUNDLE_ID` and `APPLE_PRIVATE_KEY` (App Store Connect → In-App Purchase key). Give the service account "View financial data" in Play Console.
3. The repo has no `firebase.json` yet: run `firebase init functions` once (keep the existing files), then `npm test` and `firebase deploy --only functions`.
4. Test with sandbox accounts (E6): buy, Restore, a slow test card that completes while the app is closed, closing the app right after paying, and a cancelled VIP after a reinstall.

## 4. Levels
After editing `assets/levels/phase_1.json` (or `phase_1_alt.json`), run `dart run tools/pack_levels.dart`. The app ships the `.gz` copy, and a test fails while the two differ. `tools/levelgen` packs automatically.

## 5. CI
`.github/workflows/snakes_slither_ci.yml` runs the level validator, the engine tests on Linux, macOS and Windows (same generator hash), and the app's analyze and tests. To block merges, mark the `levels`, `engine` and `app` jobs as required in GitHub branch protection (QA-CI-02).

## 6. Not code (owner)
- E4: store name trademark/search check.
- E5: Families policy self-certification, Data safety form, App Privacy labels.
- The 07 §14 QA checklist on real devices (performance on a Redmi 9A, UMP in the EEA, TalkBack, airplane mode, sandbox IAP).
