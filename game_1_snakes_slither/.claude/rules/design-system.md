# Design System

The look is "Light Moss and Natural Stone". Approved pictures: design/moss_stone/. Values: specs/ui/design-system-moss-stone.md. design/ui_canvas/ is the older look.

## Where values live
- lib/ui/theme/tokens.dart: `AppColors`, `AppText.serif()` (headings) and `AppText.ui()` (everything else), `AppMotion`, `AppShadows`, gradients `kGreenButton`, `kGoldButton`, `kCard`, `kPale`, `kWell`, `kVip`… Gujarati and Hindi fall back to the bundled Noto fonts. `fredoka()`/`nunito()` are old names for `ui()`; don't use them in new code.
- lib/ui/widgets/common.dart: `GameButton`, `StoneCard`, `PopupCard`, `PopupScrim`, `ScreenHeader`, `SegmentTabs`, `GoldHeading`, `InkHeading`, `Flourish`, `Ribbon`, `CoinPill`, `PlainPill`, `RoundButton`, `ProgressBar`, `PaperBackground`, `PipOnStone`, `Pressable`, `PopIn`, `fmt()`.
- lib/ui/widgets/art.dart: `ArtIcon(Art.x)`, `LineIconView(LineIcon.x)`, `PipView(PipPose.x)`.
- lib/ui/intro/: `jungle_dawn.dart` is the launch intro; Home parts that move with it are wrapped in `IntroEntrance` (`intro_stage.dart`), and Home's Pip carries `kIntroPipKey`.
- lib/ui/board/: `BoardArt` loads the board pictures, `snake_painter.dart` draws snakes, `snake_motion.dart` works out their way and timing (burrows included), `mechanic_art.dart` draws obstacles. Nothing waits for a picture.

## Hard rules
- Use the tokens and widgets above. Never introduce a new colour, font, shadow or button style that isn't in tokens.dart or the spec.
- Reuse an existing widget before creating a new one; a new shared widget goes into lib/ui/widgets/.
- Respect Reduce Motion (`AppMotion.reduced`): no bobbing, shine or confetti; keep functional motion.
- Phones 360–430 dp wide must not overflow; on tablets centre a column of at most 600 dp.
- Board drawing uses `geometry.rectOf()` / `centerOf()` so art lines up with taps. Other board rules are in AGENTS.md, UI agent section.
- Sounds and haptics from UI only via `UiFeedback.of(context)` (lib/contracts/ui_feedback.dart).
- To check a look, render the screens: `UI_SHOTS=<folder> flutter test test/ui_screenshots_test.dart` (`UI_SHOTS_WIDTH=360` for small phones, `UI_SHOTS_LOCALE=gu` or `hi` for other languages).
- gen-l10n orders text parameters by name, not by place in the sentence. Check the generated signature before calling a text with two or more values.
