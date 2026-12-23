# Release setup (Phase 1)

The code is ready for each item below. The only thing missing is a key, a file or a console step that the owner of the store and Firebase accounts has to do. Until then the app runs with test ads, launch economy defaults and local logs only.

## 1. Firebase (Analytics, Crashlytics, Remote Config)
1. Create the Firebase project and add the Android app (`com.snakesslither.snakes_slither`).
2. Put `google-services.json` in `android/app/`. The Gradle build then turns on the Google Services and Crashlytics plugins automatically.
3. Remote Config: create the keys in `lib/services/remote_config.dart` (`RemoteValues.defaults`). Their defaults are the 04 §13 launch values. List values (`gift_coins_tiers`, `rush_snakes_by_tier`) are JSON strings such as `[150,180,210,250,300]`. A fetched value takes effect on the **next** launch.
4. Every release: raise `version: x.y.z+N` in pubspec.yaml and `appBuild` in lib/contracts/app_info.dart together. Once build N is live on Google Play, set Remote Config `latest_version_code` = N so older builds show the update popup. Set `min_version_code` only to force an update.
5. Firestore: deploy the rules after each change (`firebase deploy --only firestore:rules`). Game reviews land in the `reviews` collection (one document per player).
4. `levelOverrides`: comma-separated level numbers, e.g. `42,77`. Each listed level is replaced by the same-numbered level in `assets/levels/phase_1_alt.json` (validated in CI).
5. Crashlytics alerts (velocity + crash-free) go to the team channel (LOG-22).

"Share diagnostics" in Settings controls Crashlytics and Analytics collection. When it is off, nothing is uploaded.

## 1a. GA4 analytics
1. Register the custom definitions in specs/tech/analytics.md ("GA4 Custom Definitions Checklist") **before launch**, because nothing is back-filled.
2. Link AdMob to the Firebase project (AdMob → Settings → Linked services) so total ad revenue arrives as `ad_impression`. The app's own `ad_revenue` event splits it by placement.
3. Link Google Play in Firebase for purchase validation in revenue reports.
4. Check the events in DebugView (spec "Acceptance").
5. Optional: GA4 MCP so Claude can run reports (analytics prompt, Phase 5). It needs your Google login, so run it yourself.

## 2. Build-time IDs (`--dart-define`)
| Key | What |
|---|---|
| `ADMOB_BANNER_ANDROID`, `ADMOB_INTERSTITIAL_ANDROID`, `ADMOB_REWARDED_ANDROID` | AdMob ad unit ids (test ids are the default) |
| `-PadmobAppId=…` (Gradle) | AdMob app id |
| `LB_LEVEL`, `LB_STARS`, `LB_STREAK` | Play Games leaderboard ids |
| `VERIFY_PURCHASE_URL` | URL of the deployed `verifyPurchase` function |

## 3. Purchase verification
`functions/`: set `PLAY_PACKAGE_NAME`, give the service account "View financial data" in Play Console, then `firebase deploy --only functions`. After that, test sandbox purchases and Restore (E6).

## 4. Levels
After editing `assets/levels/phase_1.json` (or `phase_1_alt.json`), run `dart run tools/pack_levels.dart`. The app ships the `.gz` copy, and a test fails while the two differ. `tools/levelgen` packs automatically.

## 5. CI
`.github/workflows/snakes_slither_ci.yml` runs the level validator, the engine tests on Linux, macOS and Windows (same generator hash), and the app's analyze and tests. To block merges, mark the `levels`, `engine` and `app` jobs as required in GitHub branch protection (QA-CI-02).

## 6. Not code (owner)
- E4: store name trademark/search check.
- E5: Families policy self-certification, Data safety form, App Privacy labels.
- The 07 §14 QA checklist on real devices (performance on a Redmi 9A, UMP in the EEA, TalkBack, airplane mode, sandbox IAP).
