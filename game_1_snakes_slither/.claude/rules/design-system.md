# Design System

The look is the UI canvas "Snake Slither Game UI", matched exactly. Reference copies: design/ui_canvas/*.dc.html (exact values per screen), design/ui_canvas/README.md (palette and type), design/brand/ (logo, Pip, icon). App copies of art live in assets/images/.

## Where values live
- lib/ui/theme/tokens.dart:
  - `AppColors`: forest #075B35, emerald #13864D, leaf #A8D94F, gold #F4B72F, cream #F7F4E8, card #FFFEF8, cardBorder #ECE5CF, text #163B28, muted #6B7F70, plus `snakePalette()` for the 8 snake colours.
  - `AppText.fredoka(size, …)` for headings and numbers, `AppText.nunito(size, …)` for body text. Gujarati and Hindi fall back to BalooBhai2 / Baloo2 automatically. Fonts are bundled in assets/fonts/.
  - `AppMotion`: durations (fast 150, base 250, popupIn 300 ms…) and `AppMotion.reduced(context)`.
  - `AppShadows`, `kGreenButton`, `kGoldButton`, `kCreamBackground`, `buildAppTheme()`.
- lib/ui/widgets/common.dart: `GameButton` (green / cream / gold), `CreamCard`, `PopupCard`, `CoinPill`, `RoundButton`, `ProgressBar`, `CreamBackground`, `Pressable`, `Bob`, `PopIn`, `ShineSweep`, `fmt()` for numbers.
- lib/ui/widgets/art.dart: `ArtIcon(Art.x)` for game art, `LineIconView(LineIcon.x)` for line icons, `LeafDecor`.

## Hard rules
- Use the tokens and widgets above. Never introduce a new colour, font, shadow or button style that isn't in tokens.dart or the canvas.
- Reuse an existing widget before creating a new one; a new shared widget goes into lib/ui/widgets/.
- home_screen.dart and intro/jungle_dawn.dart have screen-local `_k…` colours from the premium Home/intro canvas. Don't add more of these elsewhere; a colour needed on two screens belongs in `AppColors`.
- Respect Reduce Motion (`AppMotion.reduced`): no bobbing, shine or confetti; keep functional motion.
- Phones 360–430 dp wide must not overflow; on tablets centre a column of at most 600 dp.
- Board drawing uses `geometry.rectOf()` / `centerOf()` so art lines up with taps. Other board rules are in AGENTS.md, UI agent section.
- Sounds and haptics from UI only via `UiFeedback.of(context)` (lib/contracts/ui_feedback.dart).
- To check a look, render the screens: `UI_SHOTS=<folder> flutter test test/ui_screenshots_test.dart` (`UI_SHOTS_WIDTH=360` for small phones, `UI_SHOTS_LOCALE=gu` or `hi` for other languages).
