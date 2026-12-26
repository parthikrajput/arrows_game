Source docs: phase_1/06_UI_UX_SCREENS.md, ../../SPLASH_AND_INSTANT_LAUNCH.md, design/moss_stone/ (approved screens). Depends on: specs/ui/design-system-moss-stone.md, specs/ui/art-assets-moss-stone.md, specs/ui/obstacle-look-moss-stone.md.

# Spec: UI/UX Screens and Navigation Flows

## Status
Approved

## Type
Improvement

## Goal
Rebuild every Phase 1 screen and popup in the "Light Moss and Natural Stone" look. Game rules, prices, navigation and test keys do not change.

## Current State
- Screens and popups exist in `lib/ui/screens/` and `lib/ui/popups/` in the older cream and flat-green look. One is missing: the Age Gate is only in the old read-only app (`apps/snakes_slither/lib/features/onboarding/age_gate_page.dart`); `lib/` has its texts but no screen.
- They read their data from `lib/contracts/view_models.dart` and use test keys from `lib/contracts/app_keys.dart`.
- All player text is in `lib/l10n/`, in English only.
- 22 screens in the new look are ready, plus 18 sample levels with obstacles: `design/moss_stone/screens/`. The other screens have no approved picture yet. They are marked **No picture** below and are built from the shared widgets.
- Tokens, type and shared widgets have moved to `specs/ui/design-system-moss-stone.md`. Art files are in `specs/ui/art-assets-moss-stone.md`.

## Proposed Change

### 1. Rules for every screen
- Numbers, names and prices in the pictures are samples. Real values come from the data classes.
- Keep every constructor, callback and test key. A new callback must be optional.
- Sizes below are for a 390 × 844 dp phone. `y` is the distance from the top of the screen, including the status bar.
- Status bar icons are dark on every screen. The launch screen is the same colour, so there is no switch.
- Where a screen differs from its picture on purpose, the line says **[differs from picture]** with the reason.

### 2. Layout rules
- Phones: portrait only. Tablets (short side 600 dp or more): one centred column of at most 600 dp on paper. In landscape the booster cards move to the right of the board.
- Side gap 16 dp. Header row at y 50, height 44.
- A screen taller than the phone scrolls. The header and the main button stay visible.
- Short phones (under 760 dp high): Pip's stage gets smaller first, then the gaps. Text and buttons do not shrink.

**Board size**
`cell = floor(min((screenWidth - 32) / cols, availHeight / rows))`
`availHeight = screenHeight - safeTop - safeBottom - 64 (HUD) - 88 (boosters) - bannerReserve - 16`

- The smallest cell is 29 dp (11 × 11 board on a 360 dp phone).
- The stone frame is drawn **outside** the cells, in the 16 dp side gap: at most 14 dp on each side. **[differs from picture]** In the picture the frame sits inside the 358 dp board. That would make 11 × 11 cells too small on a 360 dp phone.
- Booster cards are 98 × 108 dp when there is room. If the board would fall under 29 dp per cell, they become 98 × 72 dp: icon on the left, name on the right.
- The text line above the board is hidden if there is no room for it.
- The banner area (L11 and up, not for VIP) is reserved before the ad loads, with an 8 dp gap above it. The board never jumps.

### 3. Screen list
| # | Screen or popup | Class | Picture |
|---|---|---|---|
| 1 | Splash | `JungleDawnIntro` | `splash.webp` |
| 2 | Age Gate and consent | new `AgeGateScreen` | No picture |
| 3 | Home | `HomeScreen` | `home.webp` |
| 4 | Level Map | `LevelMapScreen` | `level_map.webp` |
| 5 | Level start sheet | in `LevelMapScreen` | No picture |
| 6 | Gameplay | `GameplayScreen` | `gameplay.webp`, `gameplay_hard.webp`, and 18 obstacle levels `obstacles_l031.webp` to `obstacles_l500.webp` |
| 7 | Path preview, hint, hammer mode | in `GameplayScreen` | `path_preview.webp`, `hint.webp`, `hammer_mode.webp` |
| 8 | Tutorial tip | `TutorialTip` | No picture |
| 9 | Mechanic intro card | `MechanicIntroCard` | No picture |
| 10 | Mini shop | `MiniShopSheet` | `mini_shop.webp` |
| 11 | Pause | `PausePopup` | `pause.webp` |
| 12 | Second Chance | `SecondChancePopup` | `second_chance.webp` |
| 13 | Level Failed | `LevelFailedPopup` | `level_failed.webp` |
| 14 | Level Complete | `LevelCompletePopup` | `level_complete.webp` |
| 15 | Jungle Gift Basket, Treasure Chest | `GiftBasketPopup` | `gift_basket.webp`; chest: no picture |
| 16 | Golden Slither Rush: intro, play, results | `RushIntroPopup`, `RushScreen`, `RushResultsPopup` | `golden_slither_rush.webp`; intro and results: no picture |
| 17 | Phase Complete | `PhaseCompleteScreen` | `phase_complete.webp` |
| 18 | Daily Puzzle | `DailyScreen` | `daily_puzzle.webp` |
| 19 | Daily result | `DailyResultPopup` | No picture |
| 20 | Streak Saver | `StreakSaverDialog` | No picture |
| 21 | Lucky Spin, odds sheet | `WheelScreen` | `lucky_wheel.webp`; odds: no picture |
| 22 | Shop: Boosters, Coins, Offers | `ShopScreen` | `shop.webp`; Coins and Offers: no picture |
| 23 | Starter Pack | `StarterPackPopup` | No picture |
| 24 | VIP No-Ads Pass | `VipScreen` | `vip.webp` |
| 25 | Leaderboards | `LeaderboardsScreen` | `leaderboards.webp` |
| 26 | Settings and its sheets | `SettingsScreen` | `settings.webp`; sheets: no picture |
| 27 | Daily reminder question | `ReminderPopup` | No picture |

### 4. Screens

#### 4.1 Splash
Look, timing and launch rules: `specs/tech/splash-and-instant-launch.md`. It starts as plain paper, without a logo. Then the gold medal with Pip waking up, the game name letter by letter, the loading bar and the word "LOADING...". At the end Pip moves to his stone on Home and the bar becomes PLAY NOW. No tagline and no other decoration.

#### 4.2 Age Gate and consent (No picture)
- Paper background. One `StoneCard` in the centre, 338 wide. Title "When were you born?" in `popupTitle`, flourish, year wheel, main button "Continue".
- Year wheel: pale sunken box, chosen year in serif 33, the years above and below at 45%. No year is suggested in advance.
- "Privacy Policy" and "Terms" as links under the card.
- States: nothing chosen (Continue disabled) · under 13 (child-safe ads) · 13 and over. The Google consent form follows where the law asks for it. Its look is Google's.

#### 4.3 Home
| Part | Place | Details |
|---|---|---|
| Player pill | x 16, y 49 | 46 dp Pip portrait + "Lv. 37" |
| Coin pill | right, y 50 | 42 high; plus opens the Shop on Coins |
| Settings | right 16, y 50 | 44 dp round button |
| Left tiles | x 16; y 148, 232, 316 | Invite (gift, "+200"), Map, Ranks |
| Right tiles | right 16; y 148, 232, 316 | Free spin, Shop, Daily |
| Pip stage | stone 304 × 162 at y 520; Pip 270 × 297 at y 307 | Halo and ferns behind, four small sparkles |
| PLAY NOW | 244 × 66, centred, y 718 | Main button |
| Banner | bottom | Not for VIP |

- Tiles are 66 × 70, corner 14, gold border, art 40 dp, label 13 dp. A red dot means something is ready.
- No game name and no tagline on Home (removed on request).
- **[differs from picture]** The picture has no Ranks tile. Without it, Leaderboards cannot be opened, so Ranks goes under Map.
- While VIP is active, a small gold-edged "VIP" pill sits left of the coin pill. VIP and the Starter Pack are opened from Shop, Offers.
- PLAY NOW starts `nextLevel`. Its spoken label says "Play level 37". After all levels are cleared it opens the map.
- States: first levels (below L4: only PLAY NOW, coins and settings) · Spin locked until L10 and Daily locked until L15 (tile at 45% with a small lock and "L10" or "L15") · Daily done (green tick on the tile) · wrong phone clock (tap shows the clock message) · Rush waiting (gold `Ribbon` above PLAY NOW).
- Keys: `homeScreen`, `homePlay`, `homeMap`, `homeSettings`, `homeShop`, `homeWheel`, `homeDaily`, `homeRanks`, `homeVipChip`.

#### 4.4 Level Map
- Paper and fern stay fixed. The stone path scrolls. The path is one long snake-shaped trail.
- Header: back, world name ("Garden Meadow") centred, pill with home icon and total stars.
- The trail repeats every 4 levels, 286 dp high on a 390 dp wide screen (x, y up from the bottom): (133, 57.5), (257, 85.5), (257, 200.5), (133, 228.5). The approved picture had these centres for its 8 levels, lowest level first:
  `(133,668) (257,640) (257,525) (133,497) (133,382) (257,354) (257,239) (133,211)`
- The list is virtual: only visible tiles and one on each side are built.

| Level state | Look |
|---|---|
| Cleared | Carved stone, number, 1 to 3 gold stars under it |
| Current | Raised emerald jewel, Pip on top, green glow, gold ribbon "Level 37" |
| Locked | Same stone, number at 70%, small gold lock |
| Hard | Orange jewel with a flame, ribbon "Hard" |
| Gift level (every 10th) | Small chest above the number |
| New mechanic | Gold ribbon "New" |
| Level 500 | Ruby star jewel, larger |

- A hard or gift level that is still locked keeps its jewel or chest and adds the lock.
- **[differs from picture]** Numbers on stone get a 1.5 dp dark edge (`#3E3A1E`). The picture measures 2.1:1 without it.
- **[differs from picture]** The game data has only Normal and Hard levels. "Medium" and "Very hard" are not used. The ruby star jewel (level 42 in the picture) is kept for level 500.
- Bottom card 358 × 84, 22 dp from the bottom or above the banner: level name, "Reward: 20 coins", Play 138 × 54.
- Tap on a node opens the level start sheet. A small round button returns to the current level when it is off screen.
- States: loading (path with empty stones) · normal · Rush waiting (gold ribbon over the bottom card) · all cleared (trophy at the top, bottom card says "Replay for 3 stars").
- Keys: `mapScreen`, `mapJumpToCurrent`, `mapNode(n)`.

#### 4.5 Level start sheet (No picture)
- Bottom sheet in `PopupCard` style: level number, Hard or New ribbon, best stars, target moves, mechanics in this level as small icons, main button "Play".

#### 4.6 Gameplay
| Part | Place | Details |
|---|---|---|
| Pause + level | x 16, y 48, 46 high | One pill: pause, "Level 37", "12 moves" under it |
| Hearts | centre | White-cream pill, 3 ruby hearts |
| Coins | right | Coin pill |
| Text line | y 146 | `boardTip` |
| Board | 358 wide, y 206 | Stone frame, gold corners, snakes |
| Boosters | bottom | Hint, Shield, Hammer with count badges |

- "12 moves" counts moves made. There is no move limit. On Tuesday's Daily it reads "7 / par 9".
- Extra HUD pills, only when needed, in a row under the HUD: gems left (M026), Mongoose HP (M049), time rule of the daily modifier. These are `PlainPill` with an icon.
- With a Shield on: shell icon over the hearts pill with the charges left.
- Hard level: "Hard" tag beside the moves, gold-orange glow around the board, the line "Hard level! Plan before you tap" for 2 seconds.
- Booster states: ready · none left (badge shows "+", opens the mini shop) · locked (lock and "L15") · limit reached (45%) · active (gold card and glow).
- Snakes: realistic scales, head plates, forked tongue and one pattern for each colour. Rules: `specs/ui/art-assets-moss-stone.md`, section 2.
- Obstacles, their markers and the text line of each intro level: `specs/ui/obstacle-look-moss-stone.md`.
- Keys: `gameplayScreen`, `pauseButton`, `booster(name)`, `hammerCancel`, `hudGems`, `hudMongoose`.

#### 4.7 Board helpers
- **Path preview (hold a snake):** a dotted lane in front of the head. Free: `previewClear` dots and an arrow. Blocked: `previewBlocked` dots, a red line around the blocker and a round cross. Text line: "Red means the path is blocked".
- **Hint:** the snake to tap gets a warm gold glow. Text line: "Tap the glowing snake". The Hint card turns gold.
- **Hammer mode:** a pale pill replaces the text line: hammer icon, "Tap a snake or block", "Cancel". Things that can be hit get a thin gold line; the rest go to 60%.

#### 4.8 Tutorial tip (No picture)
- The board stays visible. A pale scrim (`#F3F1E9` at 70%) covers everything except the target, which gets a gold ring.
- `StoneCard` at the bottom: small Pip portrait, title in serif 19, one sentence, "Got it" in a small green button.
- The hand is a simple cream hand with a brown edge. It taps every 1.2 s; still when Reduce Motion is on.

#### 4.9 Mechanic intro card (No picture)
- `PopupCard` with the ribbon "New" on the top edge, mechanic name, flourish, a three-step moving board sample in a stone frame, one rule sentence, a heart note if it can cost a heart, "Got it".
- The Jungle Guide uses the same card without the ribbon.

#### 4.10 Mini shop
- Bottom sheet, 366 wide, 388 high. Title "Out of hints" (or shields, hammers), coin pill, one line about the booster, two cards (x1, x3) with gold price buttons, "Close".
- Not enough coins: the price button stays gold and opens the Shop on Coins.

#### 4.11 Pause
- Pip (`curious`) on stone above the card. "Game Paused", flourish, pill with level and moves.
- Buttons from top: Resume (green), Restart Level (gold), Sound switch, then Map and Home (pale, side by side).
- **[differs from picture]** The pill reads "Level 37 · 12 moves", not "12 Moves Left". There is no move limit. Home is added beside Map because the flow needs both.
- Restart asks for confirmation when moves were made.
- Haptics, colour-blind mode and the rest are in Settings.

#### 4.12 Second Chance
- "Pip needs a berry!", "Keep this board and play on", flourish, 116 dp ring with the seconds inside a ruby heart.
- Green: "Watch Ad, +1 heart". Gold: "Refill for 120". Note: refills left, and that a refill or an ad limits the level to 1 star. Pale: "No thanks".
- 10 seconds. The clock stops while an ad, the shop or a confirm box is open, and when the app is in the background.
- States: both offers · ad used or not available (button disabled with the reason) · no refills left (button hidden) · too few coins (opens the mini shop for coins).

#### 4.13 Level Failed
- Pip (`sad`) on stone. "Level Failed!", "Don't give up! You'll get it next time.", tip box, Retry (green), then Map and Home (pale).
- **[differs from picture]** "Out of Moves" and "Watch Ad (+5 Moves)" are not built. In this game a level fails when the hearts are gone, and the ad offer is in Second Chance. The pill on the tip box reads "Out of hearts".
- The tip matches the level's mechanic. No full-screen ad and no banner here.

#### 4.14 Level Complete
- Pip (`happy`) on stone. "Level Complete!", 3 stars that land one by one (middle one larger), reward well, gold "Claim 2X (Watch Ad)", green "Next Level", pale "Map".
- The reward shows level coins and the 3-star bonus. Claim 2X doubles the level coins only, and appears on the first clear only.
- Next: Gift Basket (every 10th level), then Golden Slither Rush (every 25th), then a possible ad, then the next level. After L500: Treasure Chest, Rush, Phase Complete.

#### 4.15 Gift Basket and Treasure Chest
- Level pill on the top edge, title, flourish, gift picture 160 dp, rewards in a well, "Collect".
- Closed: the gift moves gently, "Tap to open". Open: gold dust, rewards appear, then fly to the coin pill after Collect.
- Treasure Chest (L500, **No picture**): same card, chest picture 190 dp, "Treasure Chest", larger rewards and the Garden Hero badge.

#### 4.16 Golden Slither Rush
- Play screen: gold title, three pills (time left, snakes out, coins), gold time bar, warm stone board with gold glow, two lines of help, pale "Skip, keep 50" (the real coin count).
- Snakes keep their normal colours and patterns with a thin gold edge, so they stay easy to tell apart. No hearts, no boosters, no obstacles.
- The last 5 seconds: the time pill turns `dangerText` and the number is larger. No flashing.
- Intro (**No picture**): `PopupCard`, title, three short rules with icons (30 seconds, 10 coins each, 100 for all), Start (green), Skip (pale, asks first). Then 3, 2, 1 in gold over the board.
- Results (**No picture**): `PopupCard`, "Rush over!" or "Full clear!", snakes out, coins, bonus line, Continue (green), Map (pale).

#### 4.17 Phase Complete
- Pill "Phase 1 complete", Pip with the crown on the large stone (`hero` clip, 257 × 282 at (67, 116)), card with the gold title "Garden Hero!", short text, stars total (of 1,500), "Replay for 3 stars" (green), "Home" (pale).
- When Phase 2 is live, the main button is "Continue to level 501" and Replay becomes gold.

#### 4.18 Daily Puzzle
- Header with back and coins. Gold title, one line of text, pill with the time left.
- Streak card: 7 days on a line. Done: green tick. Today: gold ring. Later: pale coin. Day 7: chest. Coins under each day, plus a small booster icon on days 3, 5, 6 and 7.
- Today card: "Today's Special Puzzle", small board with Pip, reward, ribbon with today's modifier (for example "Fog Day"), one line with its rule.
- Main button "Play Puzzle" on the lower edge.
- The Daily has no level number: its HUD says "Daily" (`HudData.level` 0).
- Under it, on scroll: total streak days, trophy level, Streak Saver status, month calendar.
- **[differs from picture]** Reward is 100 coins (the picture shows 150). Day 4 is 150 coins (the picture shows 125). The ribbon shows the modifier, not "Medium Difficulty". Our shared standard sets these.
- States: locked before L15 · ready · done today ("Come back tomorrow" and the time) · saver offer · wrong phone clock · offline (small "will be checked later" note).
- Keys: `dailyScreen`, `dailyPlay`, `dailySaver`.

#### 4.19 Daily result (No picture)
- `PopupCard` with Pip (`happy`): day name, stars, moves and target, two reward wells (clear and streak), green date stamp, tomorrow's reward, "Collect".

#### 4.20 Streak Saver (No picture)
- `PopupCard`, pale leaf picture, "Save your streak?", current streak, what comes next, gold "Save for 200", green "Watch Ad", pale "No thanks". One line: the missed day's reward is not given.

#### 4.21 Lucky Spin
- Header: back, coins, and a round "i" button for the odds. Gold title, wheel 360 dp, pill "1 Free Spin Available Today", green "Spin Free", gold "Watch Ad (Spin Again)".
- **[differs from picture]** The prizes are the real ones: 20, 50, 75, 100 and 500 coins, 1 Hint, 1 Shield, 1 Hammer. "200 Coins" and "Free Spin" are not prizes.
- Segment colours by position: cream, amber, cream, green, and again. Cream `#F0E6CF` with `ink` text. Amber `#8F561A` and green `#1F6A45` with `creamText`. **[differs from picture]** The amber is darker so the text reaches 5.7:1. The 500 jackpot is on green with a gold star.
- The wheel spins for 2.5 s and stops on the result that was already decided. Reduce Motion: no spin, the winning part lights up.
- Prize popup: prize picture, name, "Collect".
- Odds sheet (**No picture**): list of 8 prizes with the chance of each, at body size. It opens from the "i" button and from Settings.
- States: free spin ready · used (time to the next one) · ad ready or not · locked before L10 · wrong phone clock.
- Keys: `wheelScreen`, `wheelSpinFree`, `wheelSpinAd`, `settingsOddsSheet`.

#### 4.22 Shop
- Header: back, gold title, coins. `SegmentTabs`: Boosters, Coins, Offers.
- **Boosters:** free coins card (gift, "Free +50 coins", "Watch Ad", how many left today), then a 2-column grid: each booster x1 and x3 with a gold price button. Locked boosters show "Unlocks at L25".
- **Coins (No picture):** 4 wide cards: coin picture that grows with the pack, amount, store price in a green button. Ribbons "Popular" and "Best Value".
- **Offers (No picture):** Starter Pack card with the time left and what is inside; VIP card in emerald.
- Buying with coins asks once. While the store works, the button shows a ring and other buttons wait.
- States: loading prices · store not available (packs at 45%, "Store unavailable") · pending · success (gold dust) · error (one clear line).
- Footer: Restore purchases, Terms. Keys: `shopScreen`, `shopTile(...)`, `shopFreeCoins`, `shopTabCoins`, `shopTabOffers`, `coinPack(id)`, `starterBuy`, `vipOpen`, `shopRestore`.

#### 4.23 Starter Pack (No picture)
- `PopupCard`: ribbon with the time left, title, the content in wells (800 coins, 3 Hint, 2 Hammer, 2 Shield), store price (green), "No thanks" (pale).

#### 4.24 VIP No-Ads Pass
- "VIP" picture, emerald card 296 × 390 with gold border and the crown on top, gold title, three benefits with ticks, gold price plate, green "Subscribe", renewal text, links Restore, Terms, Privacy.
- The price and the period always come from the store. The renewal text is 12.5 dp and is never cut.
- States: not subscribed · active ("Active until 27 Nov", Manage subscription) · ended · pending.

#### 4.25 Leaderboards
- Header with gold title. Tabs: Highest Lv, Stars, Streak.
- Top three on silver, gold and bronze steps. First place wears the crown. List of the next players. Green "You" bar at the bottom with your place.
- Player pictures are our five snake faces, chosen by player id. No photos.
- States: signed in · signed out (own numbers, "Sign in" button, steps empty) · loading · offline (last known list and a note) · empty.
- Keys: `leaderboardsScreen`, `leaderboardTab(id)`, `leaderboardsSignIn`.

#### 4.26 Settings
- Header: back, gold title with flourish. Three cards; rows are 46 high, tap area 48.

| Card | Rows |
|---|---|
| GAME | Sound, Haptics, Daily reminders (hidden for under-13s) |
| COMFORT | Colour-blind mode, Reduce motion, Brighter nights, Battery Saver |
| MORE | Jungle Guide, Spin odds, Privacy choices, Share diagnostics, Restore purchases, Report a problem, Privacy Policy, Terms |

- **[differs from picture]** The MORE card has six more rows than the picture. They already exist in the app and the store or the law needs several of them. The screen scrolls.
- Version number at the bottom. The save note sits above the MORE card and depends on Play Games sign-in: see [auth-and-account-linking.md](../tech/auth-and-account-linking.md), Settings row.
- Sheets (**No picture**), all in `PopupCard` style from the bottom: Jungle Guide grid (unseen cards as a grey shape), spin odds, privacy choices, report a problem (type, text for 13 and over, report number).
- Keys: `homeSettings` and all `settings…` keys stay.

#### 4.27 Daily reminder question (No picture)
- `PopupCard` with Pip (`happy`): badge "DAILY REMINDER", "Want a reminder?", one short text, "Remind me" (green), "Not now". Shown once, on the Daily screen after a Daily win. Rules: [daily-reminders.md](../meta/daily-reminders.md).
- Keys: `reminderPopup`, `reminderYes`, `reminderNo`.

### 5. Small shared states
| State | Look |
|---|---|
| Loading | Pale ring with gold part, 28 dp. No full-screen loader |
| Offline | `PlainPill` at the top with a small cloud: "You're offline". Play still works |
| Error | One sentence in `dangerText` and a pale "Try again" |
| Wrong phone clock | `StoneCard` with a clock: "Check your phone's date and time" |
| Short message | Dark green pill at the bottom, cream text, 2.5 s |
| Confirm box | Small `PopupCard`: question, gold or green "yes", pale "no" |

### 6. Navigation
No change from phase_1/06 §6. The Android Back button closes a popup, opens Pause from gameplay, and goes to Home from other screens. Back in Second Chance means "No thanks" and asks first.

### 7. Accessibility
Follows the design system, section 10. Also:
- Focus order: header, content, main button, other buttons.
- The board reads each snake as colour, place and direction, for example "Red snake, row 3, facing right, path blocked".
- Popups keep focus inside until they close.

### 8. Checks
All start as **Not run**.
- UI-01: Each screen with a picture matches it side by side at 390 × 844, except the lines marked [differs from picture].
- UI-02: No overflow at 360 × 640, 390 × 844 and 430 × 932.
- UI-03: Text size 2.0 in menus and 1.5 in the HUD: nothing is cut.
- UI-04: 11 × 11 board on a 360 dp phone: cells are at least 29 dp with the frame visible.
- UI-05: Text contrast passes on every screen.
- UI-06: Every tap area is at least 48 × 48 dp.
- UI-07: Colour-blind mode: all 8 snakes can be told apart in a grey screenshot.
- UI-08: Banner on and off: the board does not move when an ad loads.
- UI-09: All existing tests pass without changing a key.
- UI-10: Map scrolls from 1 to 500 at 60 fps on the Low tier phone, and tile joins cannot be seen.
- UI-11: Every state named in section 4 has a screenshot.
- UI-12: No old colour, Fredoka, Nunito or Baloo remains in `lib/ui/`.
- UI-13: Phase Complete: in every frame the crown stays on Pip's head, both eyes can be seen when open, and he does not leave the stone.

### 9. Order of work
1. Tokens, fonts and shared widgets.
2. Splash and Home.
3. Gameplay board, HUD and boosters.
4. Popups.
5. Level Map.
6. Daily, Lucky Spin, Shop, VIP, Leaderboards, Settings, Phase Complete.
7. Obstacles, after their pictures are approved.
8. Rule files and old art clean-up.

## Design
- Screens affected: all 26 rows in section 3.
- Reference: `design/moss_stone/screens/` (pictures) and `design/moss_stone/canvas/` (exact values).
- Existing widgets reused and new widgets: design system spec, section 7.
- Platform differences: tablets and landscape as in section 2; leaderboards open Play Games on Android.

## Affected Files
- `lib/ui/screens/home_screen.dart`, `level_map_screen.dart`, `gameplay_screen.dart`, `rush_screen.dart`, `daily_screen.dart`, `wheel_screen.dart`, `shop_screen.dart`, `vip_screen.dart`, `leaderboards_screen.dart`, `settings_screen.dart`, `phase_complete_screen.dart`
- `lib/ui/popups/popups.dart`, `daily_result_popup.dart`, `streak_saver_dialog.dart`, `tutorial_popups.dart`
- `lib/ui/board/board_canvas.dart`, `lib/ui/board/mechanic_art.dart`
- `lib/ui/screens/age_gate_screen.dart` (to be created, ported from the old app)
- `lib/l10n/app_en.arb` (a few new texts)
- `test/ui_screenshots_test.dart` (new pictures)
- `phases/phase_1/06_UI_UX_SCREENS.md` (point to this spec)

## Risks
- The banner height is reserved before the ad loads, or the board jumps.
- Screens marked "No picture" may not match what you expect. Look at them in the first build, or ask for pictures first.
- Detailed paper and stone pictures can make small text harder to read. Text sits on a card or a clear part of the paper.
- Large text (2.0) on Daily and Shop needs scrolling.

## Open Questions
1. **Hearts or moves?** The Level Failed picture shows "Out of Moves" and "+5 Moves". This spec keeps hearts, as in our rules. Changing to a move limit would be a new game rule and needs its own spec.
2. **Prizes and daily rewards.** The pictures show other amounts than our shared standard. This spec keeps the standard.
3. **Home tiles.** The Ranks tile is added to the approved Home, under Map. Is the place right? Also, the Invite tile promises 200 coins, but no document describes an invite reward. It needs a rule, or the tile should go.
4. **Screens without a picture.** Should they be drawn on the canvas first, or built directly from this spec?

## Implementation Notes
- 2026-10-31: lib/ui compiles again: flutter_svg restored and 7 orphan widget files from an old branch removed (bevel_button, coin_pill, heart_berries, popup_card, round_icon_button, star_row, widgets).
- 2026-11-01: Added screens: Age Gate, Golden Slither Rush (intro, play, results), VIP paywall, Starter Pack popup, Leaderboards (+ Home Ranks tab), Phase Complete, tutorial tips and mechanic intro cards; gameplay HUD gems / Mongoose HP and reserved banner slot; Settings language, Jungle Guide, wheel odds, privacy choices, Restore, Report a problem, Brighter nights, Battery Saver, Share diagnostics; Level Failed rotating tips; level and moves on Pause/Failed.
- 2026-11-05: Gujarati and Hindi done. All player-facing text is in lib/l10n/app_{en,gu,hi}.arb (gen-l10n, l10n.yaml); screens read context.l10n (lib/ui/l10n.dart, English fallback when no delegates). Mechanic cards, Jungle Guide and FTUE tips are translated by mechanic type / tip id; daily modifiers, weekdays, wheel prizes, store messages and report snackbars are translated in the routes (lib/features/l10n_logic.dart), so state and logs stay English. test/l10n_test.dart checks every key and placeholder exists in all three languages. All screens render at 360 dp in gu and hi without overflow (UI_SHOTS_LOCALE in test/ui_screenshots_test.dart).
- Canvas-painted labels (mechanic counters such as HP, Zz) stay as symbols; QA-L10N-01 on a device.
- 2026-12-20: All existing screens and popups are in the new look; checked by test/ui_screenshots_test.dart in English at 390 dp and Gujarati at 360 dp.
- 2026-12-20: Fixed: seven texts had their values in the wrong order (daily subtitle, streak saver, tomorrow reward, Rush rules, booster price and use).
- 2026-12-20: Not done: the Age Gate screen (4.2) does not exist in lib yet. The status stays Approved until it does.

## Change Request History

- 2026-10-31 | Reviewed and approved; file paths moved from apps/snakes_slither/ to the app root; current state recorded | Spec sync before implementation | user
- 2026-12-20 | All screens rewritten for the "Light Moss and Natural Stone" look; tokens moved to design-system-moss-stone.md and art to art-assets-moss-stone.md; file paths corrected to lib/ui; status back to Draft | New approved design | user
- 2026-12-25 | Daily reminder question and Settings switch added | New feature | user
- 2026-12-26 | Daily texts: HUD says "Daily" instead of "Level 0", the line under the title no longer repeats the modifier, "1 day" is singular | Found on the phone | user
- 2026-12-26 | Hindi and Gujarati removed; the game is English only | Product decision | user
- 2026-12-26 | Music switch hidden in Settings and Pause until the game has music tracks; the saved setting stays | The switch did nothing | user
