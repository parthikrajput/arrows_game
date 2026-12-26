# Spec: Authentication, Play Games Link and Cloud Save

## Status
Implemented

## Type
New Feature

## Goal
Let a player keep their progress across reinstalls and devices by linking Google Play Games, without ever blocking play: no sign-in wall, no daily re-login, and no data lost when an account already has a save.

---

## Current State
- Firebase Anonymous Auth already existed for the online Ranks (`leaderboard/{uid}`), only for players 13+ after the age gate.
- Play Games (`games_services`) already signed in at Stage B for the three leaderboards.
- This spec adds the Play Games → Firebase link and a Firestore cloud save.

---

## Decisions (where the earlier drafts disagreed)
The shared standard wins (§13 Phase 2 backend, §17.27, §17.36, §17.37):
1. **No welcome dialog and no email sign-in.** Play never waits on auth. Anonymous first, Play Games link later. (The earlier draft's 3-way welcome dialog ran before the age gate and offered email accounts to children; both are dropped.)
2. **Play Games Services v2 on Android** (answers former AUTH-01). Firebase provider `playgames.google.com`, using the PGS server auth code. No `google_sign_in` package.
3. **Link conflict: the player keeps one save, never a merge** (§17.36). No `mergeAnonymous` function.
4. **Under 13: no link and no cloud save** (§17.27 keeps them anonymous; the app already gives children no lasting account id).
5. **`ageBand` / age answer is device-only** (§17.37), as are settings, ad pacing, purchases (restored from the store), trusted time, perf and intro state.
6. **Cloud save is a whole-save snapshot written by the client** to `users/{uid}`, owner-only. The Phase 2 op-log and `syncPush` Cloud Function ([offline-and-cloud-sync.md](offline-and-cloud-sync.md)) replace this when Phase 2 economy ships. Local progress is already trusted in Phase 1, so a client-written snapshot adds no new cheat.

---

## Behaviour

### Launch (Stage B, after the intro)
1. Play Games signs in as before.
2. Once Firebase is up, if the player is 13+ and the build has the ids: if the Firebase user is already linked, nothing happens. Otherwise a **quiet link** runs: only if Play Games is already signed in, never a sign-in sheet.

### Link (quiet, or Settings → "Google Play Games")
- Get a PGS server auth code for the project's web client id.
- No Firebase user (fresh install): sign in with Play Games.
- Anonymous user: `linkWithCredential`. The uid and the Ranks entry stay.
- `credential-already-in-use` (this Play Games account played before): get a fresh code, delete the anonymous Ranks entry so the player is not listed twice, sign in to the existing account.
- After moving to an existing account: no cloud save there ⇒ upload the device save. A cloud save there ⇒ conflict.

### Conflict
- If the device save is brand new (highest cleared level 0) and the cloud save has progress, the cloud save loads without asking (nothing to lose).
- Otherwise a dialog shows both saves (level · stars · coins): **Keep this device** (uploads it) or **Keep cloud save** (writes the synced sections into the save store, then every save-backed cubit is rebuilt and the player lands on Home). It can't be dismissed.

### Backups
- Synced sections: `progress`, `wallet`, `streak`, `daily`, `wheel`, `shop`, `tutorial`.
- Uploaded right after linking, then after level clears and streak changes at most once a minute, and always when the app goes to the background with a pending change.

### Settings row "Google Play Games"
Shown only to linked-capable players (13+, Firebase and PGS ids present). Trailing text: "Sign in" / "Signing in…" / "Signed in" / "Try again". Tapping links, or backs up now when already linked.

The save note above the MORE card follows the same state: row hidden ⇒ "Progress is saved on this device only…"; not linked ⇒ "Progress is saved on this device. Sign in to Google Play Games to keep it if you uninstall…"; linked ⇒ "Progress is backed up to Google Play Games…". Test: `test/settings_save_note_test.dart`.

---

## Affected Files
- `lib/services/cloud_save_service.dart` (new): `CloudBackend`, `FirebaseCloudBackend`, `NoCloudBackend`, `CloudSave`.
- `lib/state/account_cubit.dart` (new): link, conflict, restore, throttled backup.
- `lib/ui/popups/cloud_conflict_dialog.dart` (new).
- `lib/app/app.dart`: account cubit above the save-backed cubits; rebuild after restore; backup triggers; Stage B quiet link.
- `lib/app/router.dart`, `lib/ui/screens/settings_screen.dart`: Settings row.
- `lib/contracts/view_models.dart` (`CloudSaveData`, `SaveSummaryData`), `lib/contracts/app_keys.dart`.
- `lib/services/firebase_services.dart` (`whenStarted`).
- `packages/puzzle_core/lib/src/logging/codes.dart` (`W-ACCT-001`, `W-ACCT-002`, `I-ACCT-003`).
- `firestore.rules`, `android/app/build.gradle.kts`, `AndroidManifest.xml` (PGS app id).
- l10n: `cloud*` strings in en, gu, hi.
- `test/account_test.dart`.

---

## Database Changes
`users/{uid}` (owner read, write and delete; schema checked in `firestore.rules`):
```json
{
  "schemaVersion": 1,
  "highestCleared": 124,
  "totalStars": 360,
  "coins": 3450,
  "sections": { "progress": "<json string>", "wallet": "<json string>" },
  "updatedAt": "<server timestamp>"
}
```
`leaderboard/{uid}`: the owner may now delete their own entry.

---

## Build and Console Setup
- PGS project id and OAuth web client id are build defaults; `--dart-define=PGS_WEB_CLIENT_ID=` and `-PpgsAppId=` (empty) turn Play Games off, which hides the row.
- Steps: [handoff/RELEASE_SETUP.md](../../handoff/RELEASE_SETUP.md) §1b.

---

## Risks & Mitigations
| Risk | Mitigation |
| :--- | :--- |
| Play Games not signed in at launch | Quiet link does nothing; Settings offers the link. |
| A PGS server code works only once | A fresh code (`forceRefreshToken`) is requested before moving to an existing account. |
| Restore while cubits hold old state | Restore writes the store first, then rebuilds every save-backed cubit and returns to Home. |
| Network failure mid-link | Logged as `W-ACCT-001`; the device save is untouched; "Try again" in Settings. |

---

## Open Questions
- Account deletion (Settings → Delete account) is still part of [offline-and-cloud-sync.md](offline-and-cloud-sync.md) and not built.

## Change Request History
- 2026-12-23: Rewritten to the implemented design (Play Games v2 link, client snapshot cloud save, keep-one conflict). Welcome dialog and email sign-in dropped to follow the shared standard. Asked by the project owner.

## References & Cross-Links
- [Shared Core Standard §13, §17.27, §17.36, §17.37](../../SHARED_CORE_STANDARD.md)
- [Offline and Cloud Sync Specification](offline-and-cloud-sync.md)
- [Splash and Instant Launch Specification](splash-and-instant-launch.md)
