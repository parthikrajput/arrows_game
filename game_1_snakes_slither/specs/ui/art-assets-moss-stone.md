Source docs: design/moss_stone/ (approved art), PERFORMANCE_OPTIMIZATION.md, phase_1/03_OBSTACLE_CATALOG_PHASE_1.md. Depends on: specs/ui/design-system-moss-stone.md.

# Spec: Art and Asset Guide "Light Moss and Natural Stone"

## Status
Implemented

## Type
Improvement

## Goal
List every picture the new look needs, with its size, use and budget, and set one set of rules so new art (snakes, obstacles, later worlds) always matches.

## Current State
- The app loads `logo.webp`, `map_bg.jpg`, `pip_hero.png` and `pip_sad.png` from `assets/images/`. Other art is drawn in code.
- The approved art is in `design/moss_stone/canvas/img/` (73 files, about 13 MB). It is reference art. It is not in the app bundle.
- About 8.5 MB of that is six animated pictures of Pip.
- The 18 obstacle sample levels (L31 to L500) are redrawn in the new look: `canvas/img/lt-bm31.webp` to `lt-bm500.webp`.

## Proposed Change

### 1. Art style
| Topic | Rule |
|---|---|
| Materials | Off-white linen paper, pale carved stone, real moss, brushed gold, polished emerald |
| Light | Soft daylight from the upper left. Highlights warm white, shadows warm brown |
| Shape | Realistic volume, rounded edges, fine surface detail |
| Colour | Soft and natural. Only emerald, ruby and gold may be strong |
| Decoration | Ferns and leaves in corners only. Never under text, never on the board |
| Not allowed | Black outlines, neon, plastic shine, glass blur, dark jungle backgrounds, emoji, text inside pictures (except the game name and "VIP") |

### 2. Pip and the snakes
**Pip** (the mascot) is an emerald snake with a pale cream belly, fine scales and small amber eyes (`#D99A1C`) with a thin upright pupil. He looks calm and friendly.
- Never draw huge cartoon eyes, eyelashes, teeth, arms or a hat.
- His head, neck and body are one smooth shape. No visible join, no cut edges.
- He always sits on the carved stone with a contact shadow. On Home, the stone has moss and ferns.

| Pose | Used on |
|---|---|
| `rise` | Splash (he wakes and lifts his head) |
| `idle` | Home |
| `happy` | Level Complete |
| `hero` | Phase Complete. Calm and proud, eyes open, short blinks. He wears the emerald crown and stays on the stone |
| `curious` | Pause, Daily Puzzle |
| `sad` | Level Failed |

**Board snakes** look like real snakes seen from above. Sizes are parts of one cell.

| Part | Rule |
|---|---|
| Body | Smooth S shape. Neck 0.20 wide, widest part 0.33 to 0.36, then a long thin tail. The wave is at most 0.14 to each side, so the snake stays in its own cells |
| Head | 0.36 wide, 0.63 long, wedge shape with a round nose. Always points in the exit direction |
| Head shields | Large plates with thin dark lines: nose, brow, centre and two big plates at the back. Small scales start behind them |
| Scales | Diamond shape, about 7 across the visible back, 0.046 long. Each scale has a lighter front, a darker edge and a slightly different brightness |
| Eyes | Small, at the sides of the head. Dark rim, amber `#D99A1C`, upright pupil, one white point of light |
| Tongue | Thin red `#B3202C`, forked, 0.19 past the nose. It also shows the direction |
| Edge | Thin dark line (0.0135, at least 1.15 px) in a darker tone of the snake's own colour, never black |
| Light | From the upper left. Shine on single scales, not one long white line |
| Shadow | Soft, warm brown, 0.055 to the right and 0.07 down. Raised canopy snakes: 0.17 and 0.21 |

- When the head points to the side of the body, the neck bends in one smooth curve. The head never looks stuck on.
- Colours and patterns come from the design system, section 2.7.
- Snakes are drawn in code from the level data. They are never fixed pictures, because each level has different shapes.
- In the app, draw each body as a strip with a ready-made scale texture for its colour (made once when the app starts or shipped in an atlas), plus one head picture for each colour. Do not calculate scales on every frame.
- Below 34 dp per cell, use scales that are twice as large, so they do not flicker.
- Two snakes that touch must stay clearly apart: keep a gap of at least 12% of a cell.

### 3. Board and obstacles
- Frame: pale carved stone, gold corner pieces, small vines that stay on the frame.
- Tiles: worn stone with thin joints. Moss only in the joints. Tile contrast stays low so snakes stand out.
- Blocks: grey-green carved stone with a spiral.
- The board samples in `canvas/img/lt-b*.webp` are targets for the painter, not files to ship.

The 49 mechanics (M001 to M049) keep their rules. The look, states and markers of each one are in `specs/ui/obstacle-look-moss-stone.md`. The materials are:

| Material | Used for |
|---|---|
| Carved grey-green stone | Blocks, doors, bases, the Mongoose's plate |
| Pale weathered wood and gold bands | Cages, gates, arrow tiles, stump, bridges, nests |
| Moss, leaves and petals | Hedges, vines, lilypads, flower gates, canopy |
| Dark holes with a stone rim | Burrows |
| Gold | Parts you tap or that open: locks, lever, hub, rings |
| Ruby | Gems, lever knob, mushrooms, berries |
| Clear ice, white mist | Frost Coil, Jungle Mist |

### 4. Files to ship
Names use `snake_case`. Sizes are in pixels. "Shown" is the largest size on a 390 dp screen.

#### 4.1 Backgrounds (`assets/images/bg/`)
| File | From canvas | Size | Shown (dp) | Use |
|---|---|---|---|---|
| `paper.webp` | `lt-paper` | 780 × 1688 | full screen | Every screen and popup |
| `fern.webp` | `lt-fern` | 780 × 1688 | full screen | Corner leaves over paper |
| `table_dim.webp` | `lt-floor` | 780 × 1688 | full screen | Ready-made dimmed table behind popups |
| `map_trail.webp` | `lt-map2` | 780 × 1688, made to repeat | full width | Level map path, see 4.5 |

#### 4.2 Hero art (`assets/images/hero/`)
| File | From canvas | Size | Shown (dp) | Use |
|---|---|---|---|---|
| `title.webp` | `splash-title` | 1000 × 360 | 270 × 97 | Game name on Splash |
| `medallion.webp` | `lt-medal` | 1000 × 862 | 300 × 259 | Splash medallion |
| `stone.webp` | `lt-stone` | 1103 × 588 | 304 × 162 | Pip's stone |
| `halo.webp` | `lt-halo` | 780 × 480 | 420 × 219 | Moss wash behind Pip |
| `ferns_base.webp` | `lt-foot` | 774 × 281 | 368 × 134 | Ferns beside the stone |
| `vip.webp` | `lt-vip` | 640 × 265 | 136 × 56 | "VIP" heading |
| `daily_slab.webp` | `lslab` | 506 × 371 | 150 wide | Small board in Daily |
| `crown.webp` | `lcrown` | 420 × 420, redraw | 140 × 140 | VIP card, first place. Not on Phase Complete: there the crown is part of the `hero` clip |

#### 4.3 Wheel (`assets/images/wheel/`)
| File | From canvas | Size | Use |
|---|---|---|---|
| `wheel_disc.webp` | `lt-sp-disc` | 860 × 860 | Turns. No text inside |
| `wheel_rim.webp` | `lt-sp-rim` | 1150 × 1150 | Fixed rim and pointer |
| `wheel_foot.webp` | `lt-sp-foot` | 1150 × 1150 | Moss and fern foot |

Prize names and icons are drawn over the disc in code, so they can be translated. The disc needs segment colours that pass contrast: see `specs/ui/ui-ux-screens.md`, Lucky Spin.

#### 4.4 Icons (one atlas, `assets/images/icons.webp`)
Source pictures are 256 × 256. The largest icon is shown at 64 dp.

| Icon | From canvas | Use |
|---|---|---|
| `coin`, `coins` | `hcoin`, `lcoins` | Coin pill, rewards, coin packs |
| `gift`, `map`, `spin`, `shop`, `daily` | `hgift`, `hmap`, `hspin`, `hshop`, `hdaily` | Home tiles; gift also on Gift Basket; `hshop` is the chest |
| `firefly`, `shield`, `shell`, `hammer` | `lfly`, `lshield`, `lshell`, `lham` | Boosters. Use one hammer picture everywhere (`lham`) |
| `heart`, `flame`, `lock`, `star` | `px-heart`, `px-flame`, `px-lock`, `lstar` | HUD, map, rewards |
| `free_spin` | `lfree` | Not shipped. Free Spin is not a real wheel prize |
| `face_green`, `face_blue`, `face_gold`, `face_ruby`, `face_violet` | `face-*`, `home-face` | Player pictures, 160 × 160 |

The shield booster is called Safety Shell Shield. Use `shield` on the booster bar and `shell` in the shop, as approved.

The obstacle atlas `assets/images/obstacles.webp` (2048 × 2048 at most) is described in the obstacle look spec, section 7.

#### 4.5 Level map
- The approved picture is one screen with 8 levels. The app needs 500 levels.
- Draw the path as one tile that joins itself at the top and bottom: 4 levels per repeat, 286 dp high on a 390 dp wide screen.
- The tile holds only the path, moss and plants. Level buttons, numbers, stars, locks, chests and Pip are drawn over it.
- The path must look like one smooth snake body. No straight zigzag.
- Node positions for one tile are in `specs/ui/ui-ux-screens.md`, Level Map.

#### 4.6 Pip animations
Each clip is shown at 270 × 297 dp or smaller.

| Clip | Frames now | File now | Budget |
|---|---|---|---|
| `rise` | 56 | 0.9 MB | 0.45 MB |
| `idle` | 80 | 1.9 MB | 0.6 MB |
| `happy` | 34 | 0.8 MB | 0.4 MB |
| `curious` | 64 | 1.5 MB | 0.5 MB |
| `sad` | 84 | 1.9 MB | 0.5 MB |
| `hero` | 60 | 1.5 MB | 0.45 MB |

- Together: 2.9 MB at most. To reach it: 15 frames per second, fewer frames, quality 70, and no repeated frames.
- Only one clip is decoded at a time. A decoded frame at 440 × 484 uses about 0.8 MB, so decode frame by frame and never hold a whole clip.
- Every clip has a still picture (`still-*`, about 33 KB). It is shown first, and it is the only picture used on Low tier, with Battery Saver, and with Reduce Motion.
- Anything Pip wears or holds (like the crown) is drawn inside the clip and moves with his head. Never lay a still picture over a moving clip.
- `hero` crown: about two thirds of the head's width, its band sits on top of the head, above both eyes, with a small shadow under it. The still picture `still_hero` has the crown too.
- The first and last frame of a loop match, so there is no jump.

### 5. Export rules
- WebP only. Quality 82 for art with transparency, 78 for full backgrounds.
- Export at 3 times the shown size, at most 1200 pixels on the long side (full backgrounds: 780 × 1688).
- Transparent art has no white or dark edge. Check it on paper and on emerald.
- Shadows that belong to an object are part of its picture. Shadows of cards and buttons are drawn by the app.
- Set `cacheWidth` so pictures are decoded at the shown size.
- No atlas larger than 2048 × 2048.
- No text, numbers or prices in any picture, except `title` and `vip`.

### 6. Budgets
| Budget | Limit |
|---|---|
| All new UI pictures together | 5 MB |
| Download size of the app | 60 MB (unchanged) |
| Picture memory, Low / Mid / High tier | 48 / 96 / 160 MB (unchanged) |
| Loaded before Home is shown | `paper`, `fern`, `title`, `medallion`, `stone`, `still_rise`, `still_idle`, icon atlas: 0.8 MB |

### 7. Rights
- All art in `design/moss_stone/canvas/img/` was made for this project as 3D renders or drawings.
- Reference pictures sent during design are for direction only. They are not copied into the app or the repo.
- Every new picture needs a known source. Do not add pictures found on the web.

### 8. Old art to remove
When no screen uses them: `home_platform.png`, `logo.webp`, `map_bg.jpg`, `pip_hero.png`, `pip_platform.png`, `pip_sad.png`, `pip_sleep.png`, `sad.png`, `sleep.png`, `snake_character.jpg`, `snake_slither_logo.png`.

The app icon and store pictures in `design/brand/` still use the old look. They are a separate task.

## Affected Files
- `assets/images/**` (new files in 4.1 to 4.6, old files in section 8 removed)
- `pubspec.yaml` (asset folders)
- `lib/ui/widgets/art.dart`, `lib/ui/widgets/booster_svgs.dart`
- `lib/ui/board/board_canvas.dart` (snakes, tiles, frame)
- `lib/ui/board/mechanic_art.dart` (49 mechanics)

## Design
- Screens affected: all.
- Reference art: `design/moss_stone/canvas/img/`.

## Risks
- Scale textures use memory: 8 colours at 256 × 512 is about 4 MB. Keep them in the picture budget.
- Snakes drawn in code may look flatter than the approved samples. Build one sample level first and compare it with `screens/gameplay.webp` before doing the rest.
- The six Pip clips are three times over budget today. If 2.9 MB is not reachable at good quality, cut `curious` and reuse `idle`.
- Large pictures on a 2 GB phone can raise memory. Measure on the Low tier device before release.

## Open Questions
1. **Obstacles without a picture.** 22 of the 49 are described but not drawn. Recommended: draw them before `mechanic_art.dart` is changed.
2. **App icon and store pictures.** Update them to the new look now or later? Recommended: after the first build in the new look.

## Implementation Notes
- 2026-12-20: Pictures are in assets/images/{bg,hero,icons,pip,board}. Pip's six clips are 2.9 MB together. Old pictures and fonts are deleted.
- 2026-12-20: Deviation: icons are separate files, not one atlas. The map trail is drawn in code and repeats every 4 levels (286 dp on a 390 dp screen), not a picture tile of 8 levels.
- 2026-12-20: Follow-up: Grandpa Tortoise still has his old flat picture; app icon and store pictures are unchanged; memory is not measured on a Low tier phone.

## Change Request History
