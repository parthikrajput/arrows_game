Source docs: design/moss_stone/ (approved look), phase_1/03_OBSTACLE_CATALOG_PHASE_1.md. Depends on: specs/ui/design-system-moss-stone.md, specs/ui/art-assets-moss-stone.md, specs/gameplay/obstacle-catalog-phase-1.md.

# Spec: Obstacle Look "Light Moss and Natural Stone" (M001 to M049)

## Status
Implemented

## Type
Improvement

## Goal
Give every Phase 1 obstacle one clear look in the new stone, moss and gold style, with all its states, so players understand it at once. Obstacle rules do not change.

## Current State
- `lib/ui/board/mechanic_art.dart` draws the obstacles in the older flat, bright style.
- 18 sample levels are drawn in the new look on the canvas: `design/moss_stone/screens/obstacles_l031.webp` to `obstacles_l500.webp`. They use the real level data, so snakes and obstacles are in their true places.
- These 18 levels show 27 of the 49 obstacles and Level 500. The other 22 have no picture yet and are marked **No picture**.

## Proposed Change

### 1. Rules for all obstacles
- Seen from straight above. Light from the upper left, one soft warm shadow.
- An obstacle fills its cell (94%) and never covers the next cell, except the hedge, which sits on the frame.
- **Height tells the meaning:** flat on the tile means a snake can pass over it. Raised means it blocks.
- **Gold means it does something:** a part you can tap, or a part that opens, has gold on it. Things that only block have none.
- Every obstacle is recognisable in grey and at a 29 dp cell. Colour is never the only sign.
- Obstacles do not move on their own while the board waits, except where this spec says so.

### 2. Markers on snakes
A marker is a round badge with a gold edge. Size 43% of a cell, and never under 16 dp. Text is Roboto 700, `creamText`.

| Marker | Badge colour | Shows | Used by |
|---|---|---|---|
| Ice count | `#24607A` | Neighbours still to free | M003 |
| Key | Dark tone of the cage's snake colour | Gold key | M004, M043, M046 |
| Twin number | `#3E6B4B` | Same number on both snakes | M011, M039, M048 |
| Order number | `#1B5E3C` | 1, 2, 3 | M028 |
| Countdown | `#A84A08` | Moves left | M017, M047 |
| Way out | `#1B5E3C` | Cream arrow at the tail | M022 |
| Paw | `#6A3A14` | Gold paw: linked to the Mongoose | M049 |
| Colour wheel | `#FFF9E8` | Red, green and blue parts; the present colour is larger | M041 |
| Sleep | `#5C7861` | "Zz" | M012 |
| Berry | `#FFF9E8` | Ruby berry | M036 |

- Place: on the body, not on the head. The head and its direction stay free.
- A snake with two markers shows one near the neck and one near the tail.
- The last 3 moves of a countdown: the badge turns `#A3230F`, and the number grows once on each move.

### 3. Each obstacle

#### Blockers and gates
| Id | Look | States | Picture |
|---|---|---|---|
| M001 Garden Rock | Grey-green carved block with a spiral, raised | Hit by hammer: breaks into stone chips | L341 |
| M002 Fallen Log | Pale log over 2 to 4 cells, cut rings at both ends, moss on top | Hammer: splits in two | No picture |
| M004 Bamboo Cage | Pale bamboo bars, two gold bands, gold padlock with a gem in the key snake's colour | Locked · opens when the key snake leaves | L41, L500 |
| M005 Flower Gate | Open flower on a stone base, petals in the snake colour, gold centre | Same look always. Passing snake: petals close for 200 ms | L321 |
| M007 Lotus Bud Gate | Closed pink bud on a pad with a countdown badge | Counting · open (flat flower) | No picture |
| M009 Twig Gate | Raised wooden bars on a wooden tile, gold ties | Closed: four bars across · open: bars at the sides, floor free | L91, L500 |
| M016 Termite Mound | Brown earth mound with holes and a crack, badge `#6A3A14` with the hits left | One more crack for each hit · gone | L161, L500 |
| M019 stone gate | Two stone doors with a gold line and knob | Closed: doors meet · open: doors at the sides, dark floor free | L191 (open) |
| M029 Hedge Border | Thick leafy hedge with tiny white flowers on the board frame | Always closed | L291 |
| M030 Flower Arch Exit | Arch of petals in the snake colour on the frame | Same look always | No picture |
| M031 Closing Hedge Gap | Two hedge ends with a gap and a countdown badge | Open with count · closed (looks like M029) | No picture |
| M033 Petal Cage | Ring of raised petals in the cage colour round the snake | Closed · petals fall flat and fade | No picture |
| M042 Dry Twig Bridge | Thin dry twigs with rope over the cell | Whole · one crossing: snaps and becomes a pile of broken twigs | No picture |
| M043 Big Knot Cage | Cage like M004 with a large gold rope knot and 2 or 3 key slots | Each free key snake fills one slot · open | No picture |

#### Tiles and holes
| Id | Look | States | Picture |
|---|---|---|---|
| M006 Bamboo One-Way | Flat wooden planks with a large emerald arrow | Wrong way: arrow shakes once | L61, L291 |
| M008 Rabbit Burrows | Dark hole with a stone rim and grass. Both holes of a pair have the same ring: gold, teal, then ruby | In use: both rings and a trail between them light up, see `specs/ui/vfx-and-juice.md` 3.2. Blocked exit: ring fades to 50% | L81, L101 |
| M014 Mushroom Bumper | Three red mushrooms with cream dots on a diagonal twig | Hit: caps press down for 150 ms | L261 |
| M015 Root Bridge | Two thick roots with a flat deck, shadow on both sides | Same look always | No picture |
| M018 Fern Fork Switch | Stone tile with one fern leaf that points left or right, gold stem | Points left · points right | No picture |
| M020 Home Burrow | Burrow with a wide gold ring and a wreath of leaves | Snake goes in: warm light for 300 ms | L500 |
| M037 Sticky Swamp Mud | Flat brown mud pool, wet shine | Snake stops: one ring | No picture |
| M038 Bouncy Fern Pad | Tight green fern spiral with a gold centre | Used: springs up for 200 ms | No picture |
| M044 Twisty Burrow | Burrow like M008 with a curved gold arrow on the rim | As M008 | No picture |

#### Parts you tap
| Id | Look | States | Picture |
|---|---|---|---|
| M009 Branch Lever | Stone base with a slot, gold rod, ruby knob | Leans left or right | L91, L500 |
| M013 Spinning Lilypad | Flat green pad under the head, cream turning arrows, small flower | Tap: turns 90° in 250 ms · tangled: pad turns brown-green | L131, L500 |
| M019 Mossy Pressure Stone | Round stone with a gold ring and a mossy centre | Free: raised · snake on it: pressed, gate open | L191 |
| M034 Whirl Stump | Round wood slice over 2 × 2 cells, emerald arrows at the edge, gold hub | Turns 90° in 250 ms · cannot turn: shakes once | L341 |
| M045 Root Gear Lever | Lever like M009 with a small gold gear; thin root lines lead to its lilypads | Leans left or right; all its pads turn together | No picture |

#### Special snakes
| Id | Look | States | Picture |
|---|---|---|---|
| M003 Frost Coil | Pale, clear ice over the snake's cells. The snake stays fully visible, its colour does not fade. Ice count | Each neighbour out: one crack · free: ice breaks | L31, L161 |
| M011 Vine-Tied Twins | Three green vine loops with leaves on each snake, twin number | Both leave: vines fall | L131 |
| M012 Sleepy Python | Closed eyes, "Zz" badge | Asleep · awake (eyes open, no badge) | No picture |
| M017 Restless Caterpillar | Countdown badge | 1 to N · at 0 a heart is lost and the count starts again | L401, L491 |
| M021 Phantom Snake | Solid turn: normal snake with a thin cream dashed outline. Ghost turn: 50% see-through, full dashed outline | Changes on every move | L351 (ghost turn) |
| M022 Reverse Slither | Cream arrow badge at the tail | — | L251 |
| M023 Two-Headed Hydra | A full head at each end | — | No picture |
| M024 Giant Anaconda | Body two cells wide, larger scales | — | No picture |
| M028 Hatch Order Snakes | Order number | The next one to leave has a gold glow on its badge | L500 |
| M035 Mama Snake | Nest of pale twigs with cream eggs, speckled in the baby's colour | Waiting · mother leaves: the baby hatches on the nest cells | L351 (one hatched, one waiting) |
| M036 Hungry Caterpillar | Berry badge; the food cell is a ruby berry on a leaf | Berry eaten: badge goes | No picture |
| M039 Pond Twins | Both have the same twin number and small water rings | — | No picture |
| M041 Chameleon Snake | Colour wheel badge; the body has the present colour and its pattern | Changes colour in 300 ms after each move | L500 |
| M046 Tail-Biter Loop | Head holds the tail, small gold padlock | Closed · open: head lifts off | No picture |
| M047 Growing Caterpillar | Countdown badge and a small green bud at the tail | New cell grows in 250 ms | No picture |
| M048 Snake Parade | All parade snakes have the same twin number and a thin gold collar | — | No picture |

#### Helpers, world and boss
| Id | Look | States | Picture |
|---|---|---|---|
| M010 Jungle Mist | Thick soft white cloud that fully hides what is under it, "?" badge | Cleared: fades in 350 ms | L101, L191, L500 |
| M025 Patrolling Beetle | Bronze beetle that faces its next step; its path is a line of small gold dots | Walks one cell after each move · waits if blocked | L251 |
| M026 Jungle Gems | Ruby with eight sides in a gold setting | Collected: flies to the gem counter | L261, L500 |
| M027 Creeping Vine | Low vine leaves that fill the cell, countdown badge at its root | Grows one cell from 60% to 100% | No picture |
| M032 Canopy and Ground | Top snakes are raised, with a longer shadow and a few leaves. Covered ground snakes are at 60% and cannot be tapped | Top snake leaves: ground snake returns to 100% | L321 |
| M040 Jungle Night | Dark green-grey cover over the tiles (not the frame). Light along the last snake's route, 2 cells wide, soft edge | Brighter nights setting: cover is lighter | L401 |
| M049 Grumpy Mongoose | Brown striped mongoose with a long pale nose and an angry look, on a stone plate with a gold line, red "HP" badge | Each linked snake out: HP goes down, he pulls back · HP 0: leaf puff | L491 |
| Mongoose King (L500) | Same, 3 × 3 cells, gold and ruby crown | HP 6 to 0 · at the end the crown stays and flies to the player | L500 |

### 4. Details that follow the rules
- **Night:** dark parts still show every snake at 20% or more, and 40% or more with Brighter nights. Countdown and other badges are drawn above the dark cover at full brightness.
- **Mist:** snakes under the mist are not drawn at all. A snake that is partly outside shows only its outside part. The hint and the path preview never show what is inside.
- **Mongoose:** every linked snake has the paw badge. Without it the player cannot know which snakes to free.
- **Pressure stone:** the picture of the gate always matches the stone. Snake on the stone: gate open.
- **Hammer mode:** things the hammer can hit get a thin gold line. The rest go to 60%.

### 5. Text line above the board
Shown on the first level with the obstacle. At most 36 letters in English, so it fits one line at 19 dp. Intro levels that are not in this list get a line in the same style.

| Level | Text |
|---|---|
| 31 | Free a neighbour to melt the ice |
| 41 | Free the key snake to open its cage |
| 61 | Snakes cross only along the arrow |
| 81 | In one burrow, out of its twin |
| 91 | Tap the lever to open the gate |
| 101 | Free a snake beside the mist |
| 131 | Tap the lilypad to turn its snake |
| 161 | Slide past a mound to crack it |
| 191 | This snake holds the gate open |
| 251 | The beetle takes one step each move |
| 261 | Slide over every gem to win |
| 291 | No way out through the hedge |
| 321 | Free the top snakes first |
| 341 | Tap the stump to turn its snakes |
| 351 | A baby snake hatches in the nest |
| 401 | Light follows your last snake |
| 491 | Free the linked snakes to tire him |
| 500 | Beat the Mongoose King! |

The full rule stays on the mechanic intro card.

### 6. Extra HUD pills
Between the HUD and the text line, y 104, height 32, centred:
- Gem levels: ruby icon, "0 / 3 gems" (key `hudGems`).
- Mongoose levels: paw icon, "Mongoose HP 3" (key `hudMongoose`).
- Level 500 shows both, has the "Finale" tag, and the board has the hard-level glow.

### 7. How to draw them
- Still parts (stone, wood, flowers, burrow, nest, mongoose) are pictures in one obstacle atlas, 2048 × 2048 at most, 192 pixels for one cell. Big ones: stump 384, Mongoose 384, King 512.
- Parts that use a snake colour are drawn in grey and tinted in code, so there is one picture and not eight.
- Parts that move or change (bars, doors, lever, arrow, badges, mist, ice, night cover) are separate pictures or drawn in code.
- Badges and numbers are always drawn in code.
- Order from the bottom: tile, flat obstacles, ground snakes, raised obstacles, top snakes, ice, mist, night cover, badges.
- No blur while the game runs. Mist, ice and light are ready-made soft pictures.

### 8. Checks
All start as **Not run**.
- OBS-01: Each of the 18 sample levels matches its picture.
- OBS-02: Each obstacle has a screenshot of every state in section 3.
- OBS-03: All 49 can be told apart in grey at a 29 dp cell.
- OBS-04: Badge text reads clearly at 16 dp, contrast 4.5:1 or more.
- OBS-05: Open and closed gates can be told apart without colour.
- OBS-06: Mist never shows a hidden snake, in hint and preview too.
- OBS-07: Night shows snakes at 20%, or 40% with Brighter nights.
- OBS-08: Every Mongoose-linked snake has a paw badge, and their number is the same as HP at the start.
- OBS-09: All rule tests in `test/mechanics/` pass with no change.
- OBS-10: Level 500 runs at 60 fps on the Low tier phone.

## Affected Files
- `lib/ui/board/mechanic_art.dart` (all obstacles and markers)
- `lib/ui/board/board_canvas.dart` (drawing order, night cover, pills)
- `lib/ui/screens/gameplay_screen.dart` (HUD pills, text line)
- `lib/ui/popups/tutorial_popups.dart` (intro card samples)
- `assets/images/obstacles.webp` (to be created)
- `lib/l10n/app_en.arb`, `app_gu.arb`, `app_hi.arb` (texts in section 5)

## Design
- Screens affected: Gameplay, mechanic intro card, Jungle Guide.
- Reference: `design/moss_stone/screens/obstacles_l*.webp`; board art alone in `design/moss_stone/canvas/img/lt-bm*.webp`.
- Platform differences: none.

## Risks
- Level 500 has 30 snakes and ten obstacle types in cells of about 30 dp. Badges may feel crowded there. Check it on a small phone first.
- The app draws with code and pictures, not in 3D. Build the L41 sample first and compare it with its picture.
- Gujarati and Hindi texts in section 5 may be longer than one line. Two lines are allowed.

## Open Questions
1. 22 obstacles have no picture. Should they be drawn before the code is written? Recommended: yes.
2. The stone gate (M019) replaces the vine curtain named in the old catalog. Is that fine?

## Implementation Notes
- 2026-12-20: All 49 mechanics use pictures from assets/images/board (obstacles.webp, obstacles_big.webp) or markers drawn in lib/ui/board/mechanic_art.dart. The 22 without a canvas picture were made in the same style and have not been approved one by one.
- 2026-12-20: Intro cards show the real sprite and snake.

## Change Request History
