import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'app/app.dart';
import 'data/level_repository.dart';
import 'data/save_store.dart';
import 'logging/app_logger.dart';
import 'services/firebase_services.dart';
import 'services/remote_config.dart';
import 'services/perf/perf.dart';
import 'ui/intro/jungle_dawn.dart';

/// [args] come from the Android host, which starts Dart before the activity
/// exists (device tier, process start time).
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final launch = LaunchInfo.parse(args);

  // Global Flutter framework error handling
  FlutterError.onError = (details) {
    AppLogger.instance.error(
      'ui',
      LogCodes.uiFlutterError,
      details.exceptionAsString(),
      {'stack': details.stack?.toString()},
    );
    FlutterError.presentError(details);
  };

  // Root platform uncaught error handling
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.instance.fatal(
      'game',
      LogCodes.uncaughtException,
      error.toString(),
      {'stack': stack.toString()},
    );
    return true;
  };

  // Phones are portrait-only; tablets may rotate.
  final shortest = PlatformDispatcher.instance.views.first.physicalSize.shortestSide /
      PlatformDispatcher.instance.views.first.devicePixelRatio;
  await SystemChrome.setPreferredOrientations(
    shortest >= 600 ? DeviceOrientation.values : [DeviceOrientation.portraitUp],
  );
  final SaveStore store;
  final PerfSettings perf;
  final LevelRepository levels;
  try {
    store = await SaveStore.open();
    perf = PerfSettings(store, detected: launch.tier);
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        QualityProfile.of(perf.tier).imageCacheMb * 1024 * 1024;
    // Decoding runs off the UI thread while the system splash is up.
    warmUpIntroArt();
    // Economy numbers and level swaps fetched on the previous launch.
    FirebaseServices.applyCachedConfig(store);
    levels = await LevelRepository.loadAsset(overrides: RemoteValues.levelOverrides);
  } catch (e, st) {
    // Without a save or the level file the game can't run; say so instead
    // of leaving the player on the splash screen.
    AppLogger.instance.fatal('game', LogCodes.startupFailure, 'startup failed: $e', {'stack': '$st'});
    runApp(const StartupErrorApp());
    return;
  }
  runApp(
    SnakesSlitherApp(
      store: store,
      levels: levels,
      perf: perf,
      startServices: true,
      screenHeightPx: launch.screenHeightPx,
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    LaunchInfo.reportFirstFrame();
    launch.checkColdStart(perf.tier);
  });
}
