Source docs: ../../PERFORMANCE_OPTIMIZATION.md, ../../SPLASH_AND_INSTANT_LAUNCH.md, ../../SHARED_CORE_STANDARD.md, ../../SOUND_EFFECTS_IMPLEMENTATION.md, VFX_IMPLEMENTATION.md. Depends on: specs/ui/design-system-moss-stone.md.

# Spec: VFX and Game Feel (Snakes Slither)

## Status
Approved

## Type
Improvement

## Goal
Give every effect of Snakes Slither the new light look (gold dust, pale stone, moss, soft glows) while keeping the same triggers, phone limits and checks.

## Current State
- Effects are built in `lib/ui/board/vfx.dart`: one shared particle pool, one draw call per frame, limits per phone tier.
- Their colours fit the older cream and green look.
- Shared tier limits: ../../PERFORMANCE_OPTIMIZATION.md section 3.3 (quality profile) and the particle rules (object pool, one `drawAtlas` call).
- Bump rule: SHARED_CORE_STANDARD.md says a blocked path hits the blocker with "shake + haptic + sound" and returns (-1 Heart).
- Haptic mapping per event: ../../SOUND_EFFECTS_IMPLEMENTATION.md section 5 (SFX and haptic fire on the same frame; no haptic call when Settings Haptics is off).
- Intro effects for this game: specs/tech/splash-and-instant-launch.md section 5.

## Proposed Change
### 1. Tier limits (shared, same for all four games)
Gameplay rules never change by tier. Only visuals scale.
| Feature | Low | Mid | High |
|---|---|---|---|
| Particles (win confetti, exit sparkle) max live | 30 | 80 | 150 |
| Background ambient animation (swaying leaves, clouds) | Off (static image) | On, 30 fps update | On |
| Idle animation (snake breathing and eye blink) | Off | Only on the tapped item | All items, staggered |
| Exit trail effect | Simple fade | On | On |
| Screen shake (bump) | Off (haptic + red flash only) | On, 4 dp | On, 6 dp |
| Level Map parallax | Off | On | On |
| Shadows | Pre-baked into the sprite on all tiers | same | same |
Settings "Battery Saver" forces the Low profile. A tier is demoted after 3 janky levels (see specs/tech/performance-optimization.md once it exists).

### 2. Rendering rules (shared)
- Particles use a pre-allocated object pool and one `drawAtlas` call per frame. Counts stay inside the tier limit above.
- Glows are ready-made soft pictures drawn with normal blending. On light paper `BlendMode.plus` turns white and cannot be seen, so it is used only on dark parts (Jungle Night). No per-frame `MaskFilter.blur`, no `BackdropFilter`, no `saveLayer` per particle.
- Alpha uses `Color.withValues(alpha:)`, not `withOpacity`.
- The on-demand Ticker starts when an effect is added and stops when the queue is empty, so a static board costs 0 frames.

### 3. Gameplay effects
Event names are the same as in SOUND_EFFECTS_IMPLEMENTATION.md section 5, so sound, haptic and effect start together.

| Event | Effect | Colours |
|---|---|---|
| `path_tap` | The head swells for 170 ms (13% wider, 9% shorter) and the shadow lifts a little, within 50 ms | — |
| `path_exit` | The head leads along a curve with rounded bends and a soft side-to-side sway (0.1 cell); every part of the body passes where the head went, and the head always looks along the curve. 380–720 ms by distance; 6 gold dust points from the board edge, 400 ms | `#F6DF9E`, `#D9AA4D` |
| `path_exit_combo` | Steps 1 to 5: 6, 8, 10, 12, 14 points; from step 3 two small moss leaves | gold + `#83A852` |
| `bump` | Snake hits and returns; shake 0 / 4 / 6 dp by tier; soft red edge on the board at 35% for 180 ms; 5 stone chips | `#A3230F`, `#B9B3A2` |
| `heart_lost` | The heart cracks and fades; 6 small petals | `#B3122A`, `#E9A792` |
| `shield_absorb` | Shell closes round the hearts pill, one gold ring, 4 shell pieces | `#F0D48C`, `#FFF9E8` |
| Win | 24 leaves and gold points fall slowly behind the popup, inside the tier limit | `#83A852`, `#BCCD96`, `#E6BE69` |
| `star_1` to `star_3` | Star drops from 130% to 100%, one gold ring, 5 points | gold |
| `coins_fly` | Coins fly in a curve to the coin pill; one per 80 ms, 8 at most; the pill grows to 106% | coin art |
| Hint | Warm glow round the snake, 2.4 s loop; one firefly comes in from the Hint card | `#FFCD5A` at 50% |
| Shield on | Shell icon lands on the hearts pill | gold |
| Hammer | Hammer swings in 180 ms, hit, 10 stone chips, small dust cloud | `#8B948A`, `#DDD5BC` |
| Path preview | Dots move along the lane, 600 ms loop | `#1F6B3C` or `#B3261E` |

**Mechanics** (looks and states: `specs/ui/obstacle-look-moss-stone.md`)
| Group | Effect |
|---|---|
| Gates and cages | Part slides open, 4 leaves |
| Burrows | The head sinks into the hole and the body follows part by part, darker with depth. About 0.9 cell later the head comes out of the twin. Both rings light up, one ripple each (460 ms), and a thin trail of light runs from hole to hole, all in the ring colour of the pair: gold `#FFC65A`, teal `#63E6CF`, ruby `#FF8C86`. One light haptic when the head comes out. 900–1,400 ms |
| Turning parts | Turn 250 ms, gold centre shines once |
| Ice | 6 pale blue pieces (`#CFE3E8`) |
| Mist | Mist fades in 350 ms |
| Mud and water | One ring in the surface colour |
| Growing parts | New cell grows from 60% to 100% with 2 leaves |
| Mongoose | Pulls back, HP goes down by one; at HP 0 he vanishes in a puff of leaves |

A new mechanic uses an effect from this list first. A new effect is added only when it has a new meaning.

#### 3.1 Snake motion
- One curve is worked out for each move: the resting body, then the lane. The body is a window that slides along this curve, so every part passes where the head went. The first frame is exactly the resting snake.
- Lane bends are rounded. The sway is a sine of 0.1 cell, one wave every 1.9 cells. It starts softly and is zero at holes and at the last cell.
- The head turns with the last 0.24 cell of the curve, never in steps.
- A blocked snake goes up to the blocker and comes back the same way in 380 ms, or 800 ms through a burrow. A locked snake shivers along its body and stays in place.
- A snake that stops on new cells ends in its resting curve.

| Move | Time |
|---|---|
| Exit, stop on new cells | 300 ms + 38 ms per cell, 380 to 720 ms |
| Through a burrow | 480 ms + 70 ms per cell, 900 to 1,400 ms |
| Golden Slither Rush | 250 to 450 ms, as before |
| Reduce Motion | 150 ms, no sway, ripple or trail |

#### 3.2 Burrows
| Step | What the player sees |
|---|---|
| Head is 0.9 cell from the hole | Both the ring of this hole and the trail begin to light up |
| Head goes in | It gets up to 24% smaller and darker, and the far rim cuts it off. Ripple 1 starts, 460 ms |
| Body follows | Each part fades into the dark (`#1F1A17`) before the centre of the hole |
| 0.9 cell later | Head comes out of the twin, from dark to light. Ripple 2 and one light haptic |
| Tail has gone in | Rings and trail fade out |

- The trail is a soft S-curve with small lights that run from the first hole to its twin.
- If the twin leads straight into another burrow, the same steps happen again with the ring colour of that pair (Level 82: gold, then teal).
- Badges and wraps on the snake are hidden while its body is cut in two.
- Home Burrow (M020): the snake goes in and does not come out.

### 4. Screen effects
| Place | Effect |
|---|---|
| Splash | See `specs/tech/splash-and-instant-launch.md` section 5: one light on the ring, one on the name, a warm glow and 4 sparkles. No other particles |
| Home, popups with Pip | 4 small gold sparkles, 2.6 s loop |
| Map, current level | Green glow, 2.4 s loop |
| Hard level and Rush board | Gold-orange glow, 2.4 s loop, between 70% and 100% |
| Main button | Gold light passes once every 6 s, at 25% |
| Gift and chest | Moves gently; on open: 16 gold points and a warm glow |
| Lucky Spin | Pointer ticks on each part; the winning part lights up |
| Phase Complete | Pip appears with the crown already on (it is part of his clip), one gold ring behind him, slow leaves |

- Low tier and Battery Saver: no loops. Glows stay as still pictures, because they carry meaning.
- Reduce Motion: no particles, shake, loops or flying coins. The end result appears at once.

### 5. Data and assets
- One effects atlas per game (particles, glows, sparkles) loaded with the gameplay atlases and pre-warmed before leaving Home.
- Counts, times and sizes live in `lib/ui/board/vfx.dart`. Colours come from the design tokens, so puzzle_core stays free of art.
- Atlas pictures: gold point (2 sizes), leaf (2), petal, stone chip (3), shell piece, ice piece, ring, soft glow. 512 × 512 at most.

### 6. QA checklist
- VFX-01: Every event in section 3 has an effect or a written "no effect" decision.
- VFX-02: Low tier never exceeds 30 live particles; Mid 80; High 150.
- VFX-03: Bump on Low tier shows haptic + red flash, no shake.
- VFX-04: Battery Saver switches to the Low profile at once, rules unchanged.
- VFX-05: Reduce Motion removes shake and particles.
- VFX-06: 60 fps and jank under 1% on a Low tier device during a win with full confetti.
- VFX-07: With Haptics off no haptic call is made and visual effects still play.
- VFX-08: SFX, haptic and VFX of one event start on the same frame.
- VFX-09: A static board produces 0 frames after all effects end.
- VFX-10: Effects work for colour-blind players (never colour only; the red edge is always paired with shake or an icon).
- VFX-11: Gold points and glows can be seen on light paper and on light tiles.
- VFX-12: Nothing flashes more than 3 times in one second.

## Affected Files
- `lib/ui/board/vfx.dart`, `lib/ui/board/board_canvas.dart`
- `lib/ui/widgets/common.dart` (`ShineSweep`)
- `lib/ui/popups/popups.dart`, `lib/ui/screens/wheel_screen.dart`, `lib/ui/screens/level_map_screen.dart`
- `assets/images/vfx.webp` (to be created)
- `test/vfx_test.dart`
- `VFX_IMPLEMENTATION.md` (colours)

## Design
- Screens affected: Gameplay, Rush, Home, Level Map, Lucky Spin and the result popups.
- Reference: `design/moss_stone/screens/`. The effects themselves have no picture yet.

## Risks
- Gold on light paper is hard to see. Each gold point has a thin brown edge (`#A87428`).
- Too many particles slow down Low tier phones. The limit stays inside the pool.
- The red edge and the shake can be unpleasant for some players. Reduce Motion removes both and keeps the crack in the heart.

## Open Questions
- Effects for Phase 3 to 20 stay in each phase's own spec. They take colours from this one.

## Implementation Notes
- 2026-11-01: lib/ui/board/vfx.dart: pre-allocated ParticlePool capped by tier (30/80/150), one drawRawAtlas per frame, on-demand ticker; effects on the same cue as SFX/haptics: exit sparkle, bump shake (tier) + heart-break petals + red flash, shield pop, hammer debris; Reduce Motion and Battery Saver honoured; win confetti stays within the Low cap.
- Pending device checks: VFX-06 (60 fps on a Low device during win).
- 2026-12-20: Colours of the four existing board effects, win confetti, map glow, hard glow, sparkles and button shine are changed. Pip uses still pictures on Low tier and with Battery Saver.
- 2026-12-20: Not done: the new effects of section 3 (combo steps, red board edge, hammer swing, firefly, per-mechanic effects) and the effects atlas. Status stays Approved.
- 2026-12-20 (code is ready but not committed yet): Snake motion rebuilt in lib/ui/board/snake_motion.dart (one curve for each move, the body is a window that slides along it) and burrow effects in board_canvas.dart. Home Burrow: the snake now disappears into the hole. The dark edge of snakes is thinner and lighter. test/snake_motion_test.dart checks every move of all 500 levels.
- Deviation: a move through a burrow takes up to 1,400 ms and a long exit up to 720 ms; SHARED_CORE_STANDARD.md rule 8 says 450 ms at most. The input queue of one tap still works. Golden Slither Rush keeps 250–450 ms. Not checked: frame rate on a Low tier phone.

## Change Request History

- 2026-10-31 | Reviewed and approved; file paths moved from apps/snakes_slither/ to the app root; current state recorded | Spec sync before implementation | user
- 2026-12-20 | All effect looks and colours redefined for the light moss and stone design; triggers and tier limits unchanged; status back to Draft | New approved design | user
- 2026-12-20 | Realistic slither along the head's path, burrow entry and exit with ripple and light trail, longer move times | Moves looked stiff and linked holes were not clear | user
