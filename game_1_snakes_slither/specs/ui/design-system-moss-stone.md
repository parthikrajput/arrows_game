Source docs: design/moss_stone/ (approved screens), phase_1/06_UI_UX_SCREENS.md. Depends on: specs/ui/ui-ux-screens.md, specs/ui/art-assets-moss-stone.md.

# Spec: Design System "Light Moss and Natural Stone"

## Status
Implemented

## Type
Improvement

## Goal
Define one complete set of colours, type, shapes, shadows, motion and shared widgets for the new look: off-white linen paper, pale stone, soft moss watercolour, emerald and gold. Every screen uses only what is listed here.

## Current State
- The app uses the older "Snake Slither Game UI" look: cream background, flat green buttons with a hard bottom lip, Fredoka and Nunito fonts.
- Values live in `lib/ui/theme/tokens.dart`. Shared widgets live in `lib/ui/widgets/common.dart` and `lib/ui/widgets/art.dart`.
- `home_screen.dart` and `intro/jungle_dawn.dart` carry their own private `_k…` colours.
- The new look was approved as 22 screens. Copies are in `design/moss_stone/`: `screens/` (pictures), `canvas/` (exact values), `canvas/img/` (art).

## Proposed Change

### 0. Which source wins
1. Game rules and numbers: `SHARED_CORE_STANDARD.md`.
2. Colours, type and shared widgets: this spec.
3. Layout of each screen: `specs/ui/ui-ux-screens.md`.
4. Art files: `specs/ui/art-assets-moss-stone.md`.
5. `design/moss_stone/` shows the intended result. Numbers shown there (coins, levels, names) are samples.

Where this spec differs from the canvas on purpose, the line is marked **[differs from canvas]** with the reason.

### 1. Principles
- Calm first. The board and the one main action get the strongest contrast; everything else is quiet.
- Natural materials: paper, stone, moss, gold. No neon, no purple theme, no black outlines, no flat cartoon colours.
- Gold is trim, not filling. Use it for thin borders, stars, coins and the second action.
- One green button per screen or popup. It is always the main action. Exception: the rewarded-ad button in Second Chance.
- Light theme only. The dark Jungle Night board (M040) is a gameplay mechanic, not a theme.

### 2. Colour tokens (`AppColors`)

#### 2.1 Surfaces
| Token | Hex | Use |
|---|---|---|
| `paper` | `#F3F1E9` | Screen background colour under the paper picture; also native splash |
| `cardTop` / `cardBottom` | `#F8F5EA` / `#F2EEDF` | Card fill, top to bottom |
| `popupWash` | `#FAF8F0` at 60% | Laid over the paper picture inside popups |
| `well` | `#DDD5BC` → `#E9E2CD` | Sunken chip that shows a reward or total |
| `wellSoft` | `#D6CDB4` at 55% | Sunken tip box |
| `tableDim` | `#CFC9B6` | Average colour of the dimmed table behind popups |
| `divider` | `#A09674` at 42% | Lines between rows |
| `innerLine` | `#B0863E` at 50% | Thin second line inside cards |

#### 2.2 Text
| Token | Hex | Contrast on `paper` | Use |
|---|---|---|---|
| `ink` | `#4B4726` | 8.3 | Headings and body |
| `inkStrong` | `#2C2A18` | 12 or more | Setting names, long text |
| `inkMuted` | `#6E683F` | 5.0 | Notes, legal text |
| `bronze` | `#85601F` | 5.0 | Section labels, values, small captions |
| `link` | `#7A5A1F` | 5.6 | Links (always underlined) |
| `creamText` | `#FFF9E8` | dark surfaces only | Text on sage, green and amber |
| `goldOnGreen` | `#FBE9BC` | dark surfaces only | Label of the green button |
| `brownOnGold` | `#54380C` | gold surfaces only | Label of the gold button, ribbons |
| `dangerText` | `#A3230F` | 6.6 | "Red means the path is blocked" |
| `hardText` | `#8A3F08` | 6.6 | "Hard level!" line |

#### 2.3 Green (main action)
| Token | Hex | Use |
|---|---|---|
| `emeraldTop` | `#1F8050` | Button top |
| `emerald` | `#0D5634` | Button middle; main brand green |
| `emeraldDeep` | `#0B4A2C` | Button bottom |
| `emeraldGlow` | `#37A067` | Soft light at the button's bottom edge |
| `emeraldSmallTop` | `#17693F` | Top of small green buttons (label under 19 dp) **[differs from canvas]**: keeps small labels at 5.6:1 |
| `vipTop` / `vipMid` / `vipBottom` | `#24694A` / `#164531` / `#0F3324` | VIP card |
| `switchOn` | `#23744A` → `#3F9A68` | Switch track, on |
| `countBadge` | `#3E6B4B` | Booster count badge |
| `doneTop` / `doneBottom` | `#4F7F55` / `#35603D` | Finished streak day |

#### 2.4 Sage (quiet controls)
| Token | Hex | Use |
|---|---|---|
| `sageTop` / `sageBottom` | `#A9BDA9` / `#7E9983` | Controls that hold **only an icon or art** (back, settings, home) |
| `sageTextTop` / `sageTextBottom` | `#5C7861` / `#4C6753` | Controls that hold **text** (coin pill, level pill, Home tiles, booster cards) **[differs from canvas]** |
| `sageLightTop` / `sageLightBottom` | `#C9D6C4` / `#A9BDA6` | Sound and Music pills in Pause, with `#37411F` text |

Why the change: cream text on the canvas sage measures 1.9 to 2.9:1. Our rule is 4.5:1. The darker sage measures 4.6 to 5.9:1 and keeps the same hue.

#### 2.5 Gold
| Token | Hex | Use |
|---|---|---|
| `goldHi` | `#F7E3AC` | Border light |
| `gold` | `#C9973F` | Border middle |
| `goldMid` | `#F0D48C` | Border second light |
| `goldLo` | `#A87428` | Border dark |
| `goldEdge` | `#70490F` | Dark edge of gold headings |
| `buttonGold` | `#FBE9B8`, `#E6BE69`, `#D3A146`, `#E9C478` | Gold button, four stops |
| `iconGold` | `#F0D595` with `#8A6424` outline 0.6 | Gold line icons on sage |
| `ribbonFace` / `ribbonTail` | `#EBCB83` / `#B98A3A` | Ribbons |

#### 2.6 Signals
| Token | Hex | Use |
|---|---|---|
| `heart` | `#B3122A` | Hearts |
| `heartEmpty` | heart art, greyed, 40% | Lost heart |
| `hardGlow` | `#E39A2E` line, `#F0A032` glow | Hard board frame, hard node |
| `hardTag` | `#A84A08`, text `#FFF4DC` | "Hard" tag |
| `currentGlow` | `#3CC86E` at 65% | Current level on the map |
| `hintGlow` | `#FFCD5A` at 50% | Snake picked by the firefly |
| `previewClear` | `#1F6B3C` | Path preview, free lane |
| `previewBlocked` | `#B3261E` | Path preview, blocked lane |
| `dotBadge` | `#FF6A5C` → `#C71A1A` | "Something new" dot |
| `scrim` | `#0F1A0E` at 45% | Behind popups opened outside a board |

Colour is never the only sign. Hard also shows the word "Hard"; a blocked path also shows a cross; a lost heart is also empty.

#### 2.7 Snake colours
| Id | Body | Dark | Light | Pattern (looks like) | Tag in colour-blind mode |
|---|---|---|---|---|---|
| `red` | `#D02A22` | `#5A0808` | `#F0745A` | Polka dots: round dark spots, left and right in turn | ● |
| `green` | `#58A334` | `#1C4A12` | `#D3DC74` | Leaf veins: pale flecks along the back and to the sides | leaf |
| `blue` | `#3385CC` | `#0D3766` | `#9ED2F2` | Cross stripes: dark bands | ≡ |
| `yellow` | `#EEB636` | `#8A4D0C` | `#FFE89A` | Zigzag: brown line along the back | bolt |
| `purple` | `#7440B0` | `#2C1152` | `#B795E6` | Diamonds with a pale edge | ◆ |
| `orange` | `#EA7424` | `#7D2805` | `#FFC07C` | Rings: brown ovals with a lighter centre | ◎ |
| `pink` | `#D04A7E` | `#64103A` | `#F7AAC6` | Tiny hearts: dark spots with two lobes | heart |
| `teal` | `#169488` | `#06443F` | `#8ADFD0` | Chevrons: dark V shapes | ➤ |

**Every snake always carries its pattern** (phase_1/06 §3). The pattern colours whole scales, so it looks like real snake skin and not like a print. Normal mode mixes 80% of the Dark colour into the pattern scales. Colour-blind mode also adds the tag on the head. The head has no pattern.

#### 2.8 Board and world tint
| Token | Hex | Use |
|---|---|---|
| `tile` | `#C6BBA4` | Board tile |
| `tileJoint` | `#8D8168` | Gap between tiles |
| `frameStone` | `#F2ECDC` tint on `tile` | Board frame |
| `rushTile` | `#CDB67C` | Golden Slither Rush tile |
| `blockStone` | `#8B948A` | Carved stone block |
| `moss` | `#54762E`, `#6B9040`, `#83A852`, `#9CBD68` | Moss and grass |
| `washMoss` | `#96B068`, `#BCCD96` | Watercolour corners |

Each world keeps the same paper, buttons and type. Only the board tile and the map ground take a light tint, at most 25%, of the world colour named in that world's level plan.

### 3. Gradients
| Name | Value |
|---|---|
| `kGoldLine` | 170°: `goldHi` 0%, `gold` 38%, `goldMid` 62%, `goldLo` 100%. Used for every gold border |
| `kGreenButton` | Vertical: `emeraldTop` 0%, `emerald` 55%, `emeraldDeep` 100%. Plus a light oval at the top (`#BEF0C8` at 50%) and `emeraldGlow` at the bottom |
| `kGoldButton` | Vertical: `#FBE9B8` 0%, `#E6BE69` 46%, `#D3A146` 52%, `#E9C478` 100% |
| `kSage` / `kSageText` | Vertical: the two sage pairs in 2.4 |
| `kCard` | Vertical: `cardTop` → `cardBottom` |
| `kPale` | Vertical: `#FCF9EF` → `#E9E2CE`. Pale buttons and info pills |
| `kGoldHeading` | Vertical: `#F6DF9E` 8%, `#D9AA4D` 48%, `#A87122` 92% |
| `kProgress` | Vertical: `#FFF0BE`, `#E4B956` 60%, `#C9973F` |

### 4. Typography (`AppText`)
Two bundled font families. No downloads at run time.

| Role | Font | Weight |
|---|---|---|
| Headings, section labels, rank numbers | **Source Serif 4** | 700 |
| Everything else: buttons, HUD, body, prices | **Roboto** | 500 and 700 |

| Style | Font | Size / line (dp) | Weight | Colour | Where |
|---|---|---|---|---|---|
| `displayXl` | Serif | 46 / 55 | 700 | gold | Lucky Spin title |
| `displayL` | Serif | 41 / 49 | 700 | gold | Daily Puzzle title |
| `displayM` | Serif | 34–36 / 41–43 | 700 | gold | Shop, Settings, Garden Hero |
| `displayS` | Serif | 29–32 / 35–38 | 700 | gold | Leaderboards, Golden Slither Rush |
| `popupTitle` | Serif | 28–33 / 34–40 | 700 | `ink` | Every popup title |
| `h2` | Serif | 22 / 26 | 700 | `ink` | Card titles |
| `mapTitle` | Serif | 20 / 26 | 700 | `ink` | World name on the map |
| `boardTip` | Serif | 19 / 26 | 700 | `ink`, `hardText` or `dangerText` | Line above the board |
| `section` | Serif | 17 / 32 | 700 | `bronze` | GAME, COMFORT, MORE |
| `buttonL` | Roboto | 23–26 / 29–32 | 700 | `goldOnGreen` | Main button |
| `buttonM` | Roboto | 19–20 / 24–25 | 700 | `brownOnGold` or `goldOnGreen` | Second button |
| `buttonS` | Roboto | 15–18 / 20–23 | 700 | as button | Small buttons, pale buttons (500) |
| `hud` | Roboto | 17 / 22 | 700 | `creamText` | Coins, level pill; tabular digits |
| `body` | Roboto | 17 / 25 | 500 | `ink` | Sentences |
| `bodyS` | Roboto | 15–16 / 21–22 | 500 | `ink` | Rows, popup sentences |
| `caption` | Roboto | 12.5–13.5 / 17–19 | 500 | `inkMuted` | Notes, legal |
| `tile` | Roboto | 13 / 16 | 500 | `creamText` | Home tile labels |
| `node` | Roboto | 25–27 / 30–32 | 700 | `#FBE7B0` | Level number on the map |

Rules:
- **Gold headings** use `kGoldHeading` with a 1 dp `goldEdge` edge and a soft shadow. The edge is required: it gives 7.0:1 on paper, the gold alone does not. If the edge cannot be drawn, use `ink`.
- Gold headings are for short titles (3 words or fewer). Longer text uses `ink`.
- The "SNAKE SLITHER" name and the "VIP" word are pictures, not live text. They need a spoken label.
- Smallest text anywhere is 12.5 dp, except wheel labels (10.5 dp). Wheel prizes are also listed in the odds sheet at `body` size.
- Numbers in the HUD, prices, timers and ranks use tabular digits.
- Sentence case everywhere. Capitals only for "PLAY NOW" and the three Settings section labels.

Languages:
| Language | Headings | Body |
|---|---|---|
| English | Source Serif 4 | Roboto |
| Gujarati | Noto Serif Gujarati 700 | Noto Sans Gujarati 500, 700 |
| Hindi | Noto Serif Devanagari 700 | Noto Sans Devanagari 500, 700 |

- Same sizes, line height +10% for Gujarati and Hindi. Do not use capitals styling for these scripts.
- The Baloo fonts are removed once all screens use the new fonts. They are round and playful and do not match a serif heading.
- All listed fonts use the SIL Open Font License. Bundle each licence text in `assets/fonts/`.

### 5. Spacing, sizes and corners
- Spacing steps (dp): 4, 8, 12, 16, 24, 32, 48. Screen side gap 16.
- Corners: `xs 8` tags · `sm 11` board, tip box · `tile 14` Home tiles, booster cards, small shop cards · `card 18` cards · `popup 22` popups · `pill` half the height.
- Border width: 1.5 info pills · 2 small controls · 2.5 cards · 3 green button and popups · 4 VIP card.
- Every card and popup has a second thin line (`innerLine`, 1 dp) set 5 to 7 dp inside the border.
- Tap size: at least 48 × 48 dp. Controls drawn at 42 or 44 dp get a larger invisible tap area.

### 6. Shadows
| Token | Value | Use |
|---|---|---|
| `shSoft` | 0, 3, blur 8, `#544622` at 32% + 1 dp white line inside the top edge (55%) | Pills, round buttons, tiles |
| `shCard` | 0, 5, blur 14, `#544420` at 26% | Cards |
| `shButton` | 0, 6, blur 14, `#463A1A` at 40% | Green button |
| `shGold` | 0, 5, blur 11, `#5A4014` at 36% | Gold button |
| `shPopup` | 0, 14, blur 34, `#3C3014` at 42% | Popups |
| `shBoard` | 0, 9, blur 18, `#544420` at 36% | Board |
| `glowHard` | line 2 dp `#E39A2E`; blur 20 spread 5 at 75%; blur 46 spread 12 at 40% | Hard and Rush board |

- Shadows are warm brown, never grey or black.
- The old hard bottom lip is gone. Pressed state: move down 2 dp, shadow to 40% of its size, 140 ms.
- No `BackdropFilter`, no per-frame blur. The dimmed table behind popups is a ready-made picture.

### 7. Shared widgets
Old names stay where a widget keeps its job, so screens and tests change less.

| Widget | Status | What it is |
|---|---|---|
| `PaperBackground` | replaces `CreamBackground` | `paper` colour + paper picture. Options: `plain`, `fern`, `table` (dimmed, behind popups) |
| `GameButton.green` | restyle | `kGreenButton`, `kGoldLine` border 3, pill. Heights 42, 54, 58, 62, 66 |
| `GameButton.gold` | restyle | `kGoldButton`, gold border 2, pill. Heights 34, 40, 50, 52, 54 |
| `GameButton.pale` | replaces `.cream` | `kPale`, gold border 2, pill. Heights 34, 40–44, 52 |
| `RoundButton` | restyle | 44 dp circle, `kSage`, gold border 2, gold line icon |
| `CoinPill` | restyle | 42 dp high, `kSageText`, coin 24, amount, 24 dp gold plus |
| `PlainPill` | new | `kPale`, border 1.5, height 34–38. Timer, level label, "1 Free Spin Available Today" |
| `StoneCard` | replaces `CreamCard` | `kCard`, gold border 2.5, inner line, corner 18 |
| `PopupCard` | restyle | Paper picture + `popupWash`, gold border 3, inner line, corner 22; optional Pip on stone on top; optional level pill on the top edge |
| `GoldHeading` / `InkHeading` | new | Type rules in section 4 |
| `Flourish` | new | Gold divider, two shapes: `diamond` and `leaf`. Width 150–180 |
| `SectionLabel` | restyle | `section` style + small leaf + gold line under it |
| `GameSwitch` | restyle | 50 × 27 (40 × 22 in Pause). On: green track, gold knob. Off: `#BFB7A3` track, pale knob |
| `SegmentTabs` | new, shared by Shop and Leaderboards | Height 48, pill, gold border; active part green, others pale with `link` text |
| `Ribbon` | new | Gold ribbon with two tails. "Hard", "Level 37", daily modifier |
| `RewardWell` | new | Sunken pill, height 38, icon + amount |
| `TipBox` | new | `wellSoft`, corner 11 |
| `SnakeAvatar` | new, shared by Home and Leaderboards | Round snake face, gold border 2, soft colour behind |
| `PipOnStone` | new | Moss wash, ferns, carved stone, contact shadow, moving Pip. Sizes 212, 290, 304 |
| `ProgressBar` | restyle | Height 14–15, gold fill, brown or pale track |
| `CountdownRing` | restyle | 116 dp, stroke 8, `#E2D9C0` track, `#2C8453` fill, number in the heart |
| `BoosterCard` | restyle | 98 × 108, `kSageText`; selected: gold fill and glow; count badge top right |
| `Pressable`, `Bob`, `PopIn`, `fmt()` | keep | No change in behaviour |
| `ShineSweep` | keep, softer | Gold light at 25%, only on the one main button |
| `LeafDecor` | remove | The paper picture already has the leaves |

Each button has these states: normal, pressed, disabled (45% opacity, no shadow), loading (label replaced by a small ring, width unchanged).

### 8. Icons
- Game art (coins, gift, chest, boosters, crown): 3D pictures from `assets/images/`, through `ArtIcon`.
- Line icons (back, plus, home, gear, settings rows, switch labels): drawn in code through `LineIconView`. Round ends, stroke 1.8 to 3.
- On sage: `iconGold`. In Settings rows: `#5F7A4E` line with `#EED79C` fill.
- No emoji in the app.

### 9. Motion (`AppMotion`)
| Token | Time | Curve | Use |
|---|---|---|---|
| `press` | 140 ms | easeOut | Button press |
| `fast` | 150 ms | easeOut | Switch, tab change |
| `base` | 250 ms | easeOutCubic | Card and page changes |
| `popupIn` | 300 ms | easeOutBack | Popup appears |
| `move` | 380–720 ms; burrow 900–1,400 ms; Rush 250–450 ms | soft start, quick end | Snake slithers out |
| `bonk` | 380 ms | easeOut, then elasticOut | Blocked snake |
| `twinkle` | 2.6 s loop | easeInOut | Four small sparkles round Pip |
| `pulse` | 2.4 s loop | easeInOut | Glow on the current and hard level |

Reduce Motion: no loops, no sparkles, no shine; Pip shows his still picture; functional movement stays.

### 10. Accessibility
- Text contrast at least 4.5:1, or 3:1 for text of 24 dp and larger and for bold text of 19 dp and larger.
- Text size setting up to 2.0 in menus, 1.5 in the HUD. Pills and buttons grow in height, never cut text.
- Every picture button has a spoken label. Decoration is hidden from screen readers.
- 360 dp wide phones show every screen without overflow in English, Gujarati and Hindi.

### 11. Moving from the old tokens
Keep the old field names while screens move over, and give them the new values below. Remove the last column's names when nothing uses them.

| Old name | Old value | New value or name |
|---|---|---|
| `forest` | `#075B35` | `emeraldDeep` `#0B4A2C` |
| `emerald` | `#13864D` | `emerald` `#0D5634` |
| `emeraldLight` | `#23A766` | `emeraldTop` `#1F8050` |
| `lip`, `goldLip`, `redLip`, `secondaryLip` | — | remove (no lips) |
| `leaf`, `leafWash` | `#A8D94F`, `#E3F2D3` | `sageBottom`, `washMoss` |
| `gold`, `goldLight` | `#F4B72F`, `#FFD24A` | `gold` `#C9973F`, `goldMid` `#F0D48C` |
| `goldText` | `#4A2E00` | `brownOnGold` `#54380C` |
| `goldWash` | `#FDF0CC` | `kPale` |
| `cream`, `bgSage`, `bgCream` | `#F7F4E8` | `paper` `#F3F1E9` |
| `creamDeep`, `well`, `surfaceAlt` | — | `well` |
| `card`, `surface` | `#FFFEF8` | `cardTop` `#F8F5EA` |
| `cardBorder`, `secondaryBorder` | — | `kGoldLine` |
| `text`, `textPrimary` | `#163B28` | `ink` `#4B4726` |
| `muted`, `textSecondary` | `#6B7F70` | `inkMuted` `#6E683F` |
| `textDisabled` | `#9AA59D` | `inkMuted` with the disabled opacity |
| `red`, `hardRed` | — | `hardTag`, `hardGlow` |
| `hudPill` | green 72% | `kSageText` |
| `grass` | `#3C8A2E` | `tileJoint` and paper (no grass behind the board) |
| `coinGold`, `coinGoldDark` | — | coin art only |
| `heart` | `#FF4D5E` | `#B3122A` |
| `danger`, `previewBlocked` | `#D32F2F` | `#B3261E` |
| `previewClear` | `#2E7D32` | `#1F6B3C` |
| `vipPurple` | `#7E57C2` | `vipTop`, `vipMid`, `vipBottom` |
| `AppText.fredoka()` | Fredoka | `AppText.serif()` for titles, `AppText.ui()` for buttons and numbers |
| `AppText.nunito()` | Nunito | `AppText.ui()` |
| `_k…` colours in Home and intro | private | remove; use the tokens |

### 12. Later phases (Phase 2 to 20)
- Their UI and VFX specs keep their own rules, sizes and new pieces. They take colours, type, buttons, cards and shadows from this spec.
- World tints in the level plans stay (see 2.8).
- The `#4CAF50`, `#D7CCC8` and `#90A4AE` account badges in `specs/tech/auth-and-account-linking.md` map to `emerald`, `well` and `sageBottom` when that feature is built.
- "Wooden", "leaf" or "bark" parts named in those specs use the stone, moss and gold art family.

## Affected Files
- `lib/ui/theme/tokens.dart`
- `lib/ui/widgets/common.dart`, `lib/ui/widgets/art.dart`, `lib/ui/widgets/booster_svgs.dart`
- `lib/ui/screens/*.dart`, `lib/ui/popups/*.dart` (through `specs/ui/ui-ux-screens.md`)
- `assets/fonts/` and the fonts part of `pubspec.yaml`
- `.claude/rules/design-system.md`, `design/ui_canvas/README.md` (mark as replaced), `AGENTS.md` rule 4 "Look", `handoff/UI_TASKS.md`: these still describe the old look. Update them in the same change as the code, not before, so nobody builds from half-changed rules.
- `phases/phase_1/06_UI_UX_SCREENS.md` §2 (tokens)

## Design
- Screens affected: all.
- Reference screens: `design/moss_stone/screens/`.
- Platform differences: none in colour or type. Tablets keep one centred column of at most 600 dp.

## Risks
- Every screen changes at once. Build tokens and shared widgets first, then move screens one by one; the old names in section 11 keep the app compiling.
- Gujarati and Hindi text is wider in the Noto fonts than in Baloo. Check every screen at 360 dp.
- Gold headings without the dark edge fail contrast.
- The four rule files listed above describe the old look until the change is built.

## Open Questions
1. **Product name on screen.** The approved art says "SNAKE SLITHER". The product name in our docs is "Snakes Slither". Until decided, the art stays as approved and text uses "Snakes Slither". The name picture must be redrawn if the product name wins.
2. **Darker sage under text** (2.4). Recommended, because the canvas colour fails our contrast rule. Needs a yes.
3. **Noto fonts for Gujarati and Hindi.** Recommended. Needs a native reader's look.

## Implementation Notes
- 2026-12-20: Done in lib/ui/theme/tokens.dart and lib/ui/widgets/common.dart. Old token names stay as aliases. New shared widgets: ScreenHeader, SegmentTabs.
- 2026-12-20: Fonts ship as static files: Source Serif 4 Bold, Roboto Medium/Bold, Noto Sans and Noto Serif for Gujarati and Hindi. Follow-up: a native reader checks the Gujarati and Hindi text.

## Change Request History
