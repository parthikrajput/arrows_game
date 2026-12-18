# Architecture, State and Navigation

Who may edit which folder is in AGENTS.md. This file is how the code is layered.

## Layers (top may import below, never the other way)
1. lib/ui/: screens, popups, board painter. Gets data and callbacks only through its constructor, using the view models in lib/contracts/view_models.dart. Never imports lib/features, lib/state or lib/services, and never reads a bloc. One exception: `BoardGeometry` (lib/features/gameplay/board_geometry.dart), shared on purpose so board art and taps use the same cell positions.
2. lib/features/ (route widgets, `GameBloc`, `RushCubit`) and lib/app/ (app root, router): read the cubits, build view models, pass callbacks into lib/ui.
3. lib/state/: one `Cubit` per domain (wallet, progress, shop, iap, ads, daily, streak, wheel, settings, tutorial, compliance).
4. lib/data/ (level repository, hive_ce save store) and lib/services/ (ads, store, audio, analytics, Firebase, games services, time guard).
5. packages/puzzle_core/: pure Dart rules engine, solver and level checker. No Flutter imports; shared by four games.

## Hard rules
- State management is flutter_bloc only (`Cubit`, or `Bloc` with events for gameplay). No Riverpod, Provider or setState-held game state.
- Navigation is go_router, all routes in lib/app/router.dart. A route widget named `XRoute` turns state into a screen; screens never navigate on their own and use callbacks like `onBack`.
- Changing what a screen receives means changing lib/contracts/ first, then the screen's constructor, and noting it in handoff/CONTRACT_LOG.md.
- Services that talk to a platform (ads, store, games services) sit behind a small interface with a fake, so tests run without devices or accounts.
- Saves go through lib/data/save_store.dart (hive_ce, versioned). Never write a box directly from a cubit or screen.
- Rendering is `CustomPainter` with an on-demand `Ticker`, not Flame. A still board must cost zero frames, and static layers are cached as pictures.
- Native Android code (android/app/src/main/kotlin: GameApp, MainActivity, SplashExit) only starts the engine early and runs the splash handoff. Gameplay and screens stay in Flutter.
