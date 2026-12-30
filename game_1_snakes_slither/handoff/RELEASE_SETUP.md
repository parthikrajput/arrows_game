# Release setup (Phase 1)

The code is ready for each item below. The only thing missing is a key, a file or a console step that the owner of the store and Firebase accounts has to do. Until then the app runs with test ads, launch economy defaults and local logs only.

## 1. Firebase (Analytics, Crashlytics, Remote Config)

**Done (2026-12-23, Firebase CLI):** project `snakes-slither-0b391` ("Snakes Slither"), Android app registered, `android/app/google-services.json` downloaded, debug key SHA-1/SHA-256 added, Firestore `(default)` created in **nam5** (same as Wood Grid), `firestore.rules` deployed. `firebase.json` and `.firebaserc` point at this project. Still open: steps 3 (Authentication "Get started" + Anonymous), 4–6 below, and the phone check in §1b.
1. Create the Firebase project and add the Android app (`com.snakesslither.snakes_slither`).
2. Put `google-services.json` in `android/app/`. The Gradle build then turns on the Google Services and Crashlytics plugins automatically.
3. Online Ranks (Firestore `leaderboard`): turn on **Anonymous** sign-in under Authentication, create Firestore, then `firebase deploy --only firestore:rules`. Players under 13 never sign in or appear in it.
4. Remote Config: create the keys in `lib/services/remote_config.dart` (`RemoteValues.defaults`). Their defaults are the 04 §13 launch values. List values (`gift_coins_tiers`, `rush_snakes_by_tier`) are JSON strings such as `[150,180,210,250,300]`. A fetched value takes effect on the **next** launch.
5. Every release: raise `version: x.y.z+N` in pubspec.yaml and `appBuild` in lib/contracts/app_info.dart together. Once build N is live on Google Play, set Remote Config `latest_version_code` = N so older builds show the update popup. Set `min_version_code` only to force an update.
6. Firestore: deploy the rules after each change (`firebase deploy --only firestore:rules`). Game reviews land in the `reviews` collection (one document per player); cloud saves in `users`.
7. `levelOverrides`: comma-separated level numbers, e.g. `42,77`. Each listed level is replaced by the same-numbered level in `assets/levels/phase_1_alt.json` (validated in CI).
8. Crashlytics alerts (velocity + crash-free) go to the team channel (LOG-22).

"Share diagnostics" in Settings controls Crashlytics and Analytics collection. When it is off, nothing is uploaded.

## 1b. Play Games sign-in and cloud save
1. Play Console → Play Games Services → create the project for this app. Copy its **project id** and build with `-PpgsAppId=<id>`.
2. Play Games Services → Configuration → Credentials: add an **Android** credential (package name + SHA-1 of the debug, upload and Play signing keys) and a **Game server** credential that uses the Firebase project's OAuth **Web client**.
3. Firebase → Authentication → Sign-in method → enable **Play Games**: paste that web client's id and secret.
4. Build with `--dart-define=PGS_WEB_CLIENT_ID=<web client id>` (the `client_type: 3` entry in `google-services.json`).
5. Deploy the rules: `firebase deploy --only firestore:rules` (adds `users/{uid}` cloud saves).
6. Google Cloud → Google Auth Platform: fill in Branding (home page, privacy policy, authorised domain), then Audience → **Publish app**. While it is in "Testing", every account that is not a listed test user gets `Error 403: access_denied`.
7. Play Games Services → Publishing: publish the project. Until then only accounts under Play Games Services → Testers can sign in (a separate list from the Google Cloud test users).

Done (2026-12-23): PGS project id `948952629451` and web client `948952629451-ek8ldi3ou6dc9qbddm1m5eqn3lmakt99.apps.googleusercontent.com` are the build defaults (`build.gradle.kts`, `cloud_save_service.dart`), so steps 1 and 4 need no flags. An empty value turns Play Games off.

Done (2026-12-30, in the consoles):
- Google sign-in is **In production**. Branding has no logo on purpose: a logo makes Google's verification required. Google shows "Your branding is not being shown to users" until the branding is verified; this does not block sign-in.
- The Play Games Services project is **published to all users**. Some of its details can no longer be edited, and any leaderboard or achievement published later can't be deleted. Saved games and Recall are off (cloud save uses Firestore).
- Credentials: Android for all five signing keys (the four SHA-1s in §1c and the debug key `FF:74:8F:A8:F1:C6:08:5D:20:E1:51:CE:81:82:80:A2:A7:B8:BC:5E`), plus the Game server. New installs use the current Play signing key. A new signing key needs an Android OAuth client in Google Cloud and then a credential here.

Still to check:
- On a phone, with the game installed from Google Play: sign in with an account that was never a tester, then reinstall and confirm the progress comes back. This also proves step 3.
- Optional: apply for branding verification once the new home page is live (§5a).

Without steps 1 and 4 the "Google Play Games" row in Settings is hidden and nothing signs in. Players under 13 never see it.

## 1a. GA4 analytics
1. Register the custom definitions in specs/tech/analytics.md ("GA4 Custom Definitions Checklist") **before launch**, because nothing is back-filled.
2. Link AdMob to the Firebase project (AdMob → Settings → Linked services) so total ad revenue arrives as `ad_impression`. The app's own `ad_revenue` event splits it by placement.
3. Link Google Play in Firebase for purchase validation in revenue reports.
4. Check the events in DebugView (spec "Acceptance").
5. Optional: GA4 MCP so Claude can run reports (analytics prompt, Phase 5). It needs your Google login, so run it yourself.

## 1c. Release signing (upload key)
- Upload key: `%USERPROFILE%/keystores/snakes_slither_upload.jks` (alias `upload`, RSA 4096, valid 10,000 days). Its passwords are in `android/key.properties`, which git ignores. **Back up both files somewhere safe (password manager).** Losing them means asking Google for an upload key reset.
- `android/app/build.gradle.kts` signs release builds with it whenever `android/key.properties` exists; without it the release build stops.
- Upload key SHA-1 `6E:46:79:16:5E:84:3B:6F:F1:75:D5:4B:44:78:3A:7C:9F:76:1F:FD`. On the first upload, accept **Play App Signing**: Google re-signs installs with its own app signing key, whose SHA-1 must be in Firebase and in a Play Games Android credential (Play Console → Test and release → App integrity).
- Play App Signing keys (Play Console → App signing), all registered in Firebase. Each SHA-1 needs a Play Games Android credential, or sign-in fails for Play Store installs:
  - current app signing key: SHA-1 `24:49:22:83:A1:F0:B9:8E:62:89:22:2F:E2:43:40:E8:18:F6:7A:20`
  - previous key: SHA-1 `E3:F4:B8:93:9D:44:97:CD:CD:2C:B5:50:A8:73:78:C8:71:A2:88:51`
  - post-quantum key (beta): SHA-1 `40:D2:C9:3C:01:5B:D7:3B:21:2D:20:5E:A0:64:F7:31:24:85:B8:01`
- Internal testing: release 1 (1.0.0) rolled out 2026-12-24; testers list "Snakes Slither internal".
- Build: use the command in section 2, then upload `build/app/outputs/bundle/release/app-release.aab`.

## 2. Build-time IDs (`--dart-define`)
| Key | What |
|---|---|
| `ADMOB_BANNER_ANDROID`, `ADMOB_INTERSTITIAL_ANDROID`, `ADMOB_REWARDED_ANDROID` | AdMob ad unit ids (test ids are the default) |
| `-PadmobAppId=…` (Gradle) | AdMob app id |
| `LB_LEVEL`, `LB_STARS`, `LB_STREAK` | Play Games leaderboard ids |
| `VERIFY_PURCHASE_URL` | URL of the deployed `verifyPurchase` function |

A release build **stops** when the upload key, the AdMob app id, an ad unit id or `VERIFY_PURCHASE_URL` is missing, or when an AdMob id is Google's test id (`checkReleaseConfig` in `android/app/build.gradle.kts`). The leaderboard ids are not checked.

```
flutter build appbundle --release -P admobAppId=<app id> --dart-define=ADMOB_BANNER_ANDROID=<id> --dart-define=ADMOB_INTERSTITIAL_ANDROID=<id> --dart-define=ADMOB_REWARDED_ANDROID=<id> --dart-define=VERIFY_PURCHASE_URL=<https url>
```

Before the first release, open AdMob → **Privacy & messaging** and publish the European regulations message for this app. The app asks for ads only after Google's consent tool (UMP) says it may. If that tool can't read the app's setup, **no ads show at all**.

To try a release build on your own phone without these values, add `-P allowTestConfig=true`. Never upload that build: its ads earn nothing and purchases are not delivered.

## 3. Purchase verification
1. App Check (required, or every purchase waits forever): in the Firebase console register the Android app with **Play Integrity** (add the SHA-256 of the Play signing key). Debug builds print a debug token in the device log; add it under App Check → Manage debug tokens.
2. `functions/`: set `PLAY_PACKAGE_NAME` and give the service account "View financial data" in Play Console.
3. The repo has no `firebase.json` yet: run `firebase init functions` once (keep the existing files), then `npm test` and `firebase deploy --only functions`.
4. Test with sandbox accounts (E6): buy, Restore, a slow test card that completes while the app is closed, closing the app right after paying, and a cancelled VIP after a reinstall.

## 4. Levels
After editing `assets/levels/phase_1.json` (or `phase_1_alt.json`), run `dart run tools/pack_levels.dart`. The app ships the `.gz` copy, and a test fails while the two differ. `tools/levelgen` packs automatically.

## 5. CI
`.github/workflows/snakes_slither_ci.yml` runs the level validator, the engine tests on Linux, macOS and Windows (same generator hash), and the app's analyze and tests. To block merges, mark the `levels`, `engine` and `app` jobs as required in GitHub branch protection (QA-CI-02).

## 5a. Website and Play Console App content
Home page https://snakes-slither-0b391.web.app/ (source `hosting/index.html`, with its pictures in `hosting/img/` and fonts in `hosting/fonts/`). It says "Coming soon to Google Play"; change that to a store link when the game is public.

Privacy policy https://snakes-slither-0b391.web.app/privacy and deletion page https://snakes-slither-0b391.web.app/delete (source `hosting/privacy.html`, `hosting/delete.html`; `firebase deploy --only hosting`). The Data safety, Ads, Content rating and Target audience answers are in [PLAY_DATA_SAFETY.md](./PLAY_DATA_SAFETY.md).

## 6. Not code (owner)
- **Trader status:** declare it in Play Console by February 2027, or Google removes the apps from Google Play (notice seen 2026-12-30).
- E4: store name trademark/search check.
- E5: Families policy self-certification, Data safety form, App Privacy labels.
- The 07 §14 QA checklist on real devices (performance on a Redmi 9A, UMP in the EEA, TalkBack, airplane mode, sandbox IAP).
