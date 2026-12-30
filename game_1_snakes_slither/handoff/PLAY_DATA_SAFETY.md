# Play Console: Data safety, Ads and App content answers
What to enter in Play Console → App content for Snakes Slither, worked out from the app code (2026-12-26).

Related docs: [RELEASE_SETUP.md](./RELEASE_SETUP.md) · [Privacy policy page](../hosting/privacy.html) · [Deletion page](../hosting/delete.html)

Update this file and the privacy page together whenever an SDK, a data field or a server is added.

## Links
- Privacy policy: https://snakes-slither-0b391.web.app/privacy
- Account and data deletion: https://snakes-slither-0b391.web.app/delete
- Pages: `hosting/privacy.html` and `hosting/delete.html`; publish with `firebase deploy --only hosting`. Links have no trailing slash (`/privacy/` is a 404).

## Ads
Contains ads: **Yes** (Google AdMob; banner, interstitial, rewarded).

## Data safety: overview questions
| Question | Answer |
|---|---|
| Does the app collect or share any of the required user data types? | Yes |
| Is all user data encrypted in transit? | Yes (all Firebase, AdMob and Play traffic is HTTPS) |
| Which account creation methods does the app support? | OAuth (Google Play Games sign-in), for players 13+ |
| Delete account URL | https://snakes-slither-0b391.web.app/delete |
| Can users request that some or all of their data is deleted without deleting their account? | No (deletion removes the account and its online data) |

## Data safety: data types
"Shared" = sent to a third party that uses it for its own purposes (AdMob). Firebase processes data on our behalf, which Play does not count as sharing. Nothing is processed ephemerally.

| Category → type | Collected | Shared | Required or optional | Purposes | Source in the app |
|---|---|---|---|---|---|
| Personal info → Name | Yes | No | Optional | App functionality, Account management | Play Games gamer name on the Firebase account (cloud save link) |
| Personal info → User IDs | Yes | No | Required | App functionality, Account management | Firebase user ID (online Ranks, 13+), Play Games player ID |
| Financial info → Purchase history | Yes | No | Optional | App functionality | Product + purchase token sent to the `verifyPurchase` function |
| Location → Approximate location | Yes | Yes | Required | Advertising or marketing, Analytics, Fraud prevention | IP-based, by the AdMob SDK |
| App activity → App interactions | Yes | Yes | Required | Analytics, Advertising or marketing, Fraud prevention | Firebase Analytics events; AdMob ad interactions |
| App activity → Other actions | Yes | No | Optional | App functionality | Game progress in the cloud save and Ranks entry; review stars |
| App activity → Other user-generated content | Yes | No | Optional | App functionality, Analytics | Note typed in the game review popup (13+), Firestore `reviews/{uid}` |
| App info and performance → Crash logs | Yes | Yes | Required | Analytics, Advertising or marketing, Fraud prevention | Crashlytics ("Share diagnostics" toggle); the AdMob SDK also collects crash logs, per Google's disclosure page |
| App info and performance → Diagnostics | Yes | Yes | Required | Analytics, Advertising or marketing, Fraud prevention | Crashlytics logs, "Report a problem"; AdMob SDK performance data (not covered by "Share diagnostics") |
| Device or other IDs | Yes | Yes | Required | Advertising or marketing, Analytics, Fraud prevention, App functionality | Advertising ID (AdMob, 13+ with consent), Firebase installation and app instance IDs, App Check |

Not collected: email, phone, address, precise location, contacts, photos/videos, audio, files, calendar, messages, web history, health, other financial info, installed apps.

Advertising ID declaration: Yes; Advertising or marketing, Analytics (ad measurement by AdMob; Firebase Analytics does not collect it), Fraud prevention.

## Other App content answers
| Item | Answer |
|---|---|
| Privacy policy | https://snakes-slither-0b391.web.app/privacy |
| Ads | Yes |
| App access (sign-in details) | All features are available without special access: no login needed (Play Games sign-in is optional) |
| Target audience | Mixed audience per the docs (10–50): tick 9-12, 13-15, 16-17 and 18+ (the privacy page says ages 10 and up). The game shows a neutral age gate first. The owner completes the children's privacy certification. |
| Government apps / Financial features / Health | No / None / No |
| Content rating questionnaire | Category Game. No violence, fear, sexual content, drugs, gambling with real money or crude humour. Users can't chat or share content (Ranks show generated names only; game reviews go to the developer only). Contains ads and in-app purchases (digital). The Lucky Spin awards in-game items only, can't be bought with money and shows its odds. |
