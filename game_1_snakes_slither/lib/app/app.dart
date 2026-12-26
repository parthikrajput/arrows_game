import 'dart:async' show Completer, Timer, unawaited;
import 'dart:io' show Directory;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

import '../contracts/ui_feedback.dart';
import '../contracts/view_models.dart';
import '../data/level_repository.dart';
import '../data/save_store.dart';
import '../data/save_values.dart';
import '../features/meta/reminders.dart';
import '../logging/app_logger.dart';
import '../logging/tap_logger.dart';
import '../services/ads_service.dart';
import '../services/analytics.dart';
import '../services/audio_service.dart';
import '../services/firebase_services.dart';
import '../services/leaderboard_service.dart';
import '../services/cloud_save_service.dart';
import '../logging/log_file_sink.dart';

import 'package:path_provider/path_provider.dart';

import '../services/games_service.dart';
import '../services/perf/perf.dart';
import '../services/reminder_service.dart';
import '../services/store_service.dart';
import '../services/time_guard.dart';
import '../state/account_cubit.dart';
import '../state/ads_cubit.dart';
import '../state/compliance_cubit.dart';
import '../services/admob_service.dart';
import '../state/daily_cubit.dart';
import '../state/iap_cubit.dart';
import '../state/progress_cubit.dart';
import '../state/reminder_cubit.dart';
import '../state/settings_cubit.dart';
import '../state/shop_cubit.dart';
import '../state/streak_cubit.dart';
import '../state/tutorial_cubit.dart';
import '../state/wallet_cubit.dart';
import '../state/wheel_cubit.dart';
import '../contracts/app_keys.dart';
import '../ui/board/board_art.dart';
import '../ui/widgets/art.dart';
import '../ui/intro/jungle_dawn.dart';
import '../ui/popups/cloud_conflict_dialog.dart';
import '../ui/theme/tokens.dart';
import '../services/review_service.dart';
import '../state/review_cubit.dart';
import '../state/update_cubit.dart';
import 'router.dart';

class SnakesSlitherApp extends StatefulWidget {
  const SnakesSlitherApp({
    super.key,
    required this.store,
    required this.levels,
    this.ads,
    this.clock,
    this.audio,
    this.analytics,
    this.storeService,
    this.verifier,
    this.games,
    this.perf,
    this.cloud,
    this.reminders,
    this.startServices = false,
    this.screenHeightPx,
  });
  final SaveStore store;
  final LevelRepository levels;
  final AdsService? ads;

  /// Tests pass a fake clock to cross midnight or wind time back.
  final Clock? clock;

  /// Tests pass a silent one.
  final AudioService? audio;
  final Analytics? analytics;

  /// Tests pass a fake store and verifier.
  final StoreService? storeService;
  final PurchaseVerifier? verifier;
  final GamesService? games;
  final PerfSettings? perf;

  /// Play Games link and cloud save; tests pass a fake.
  final CloudBackend? cloud;

  /// Daily reminders; tests pass a fake.
  final ReminderService? reminders;

  /// Log file and Firebase (the real app only; tests leave them off).
  final bool startServices;

  /// Whole screen height from Android, so the intro starts on the splash medal.
  final int? screenHeightPx;

  @override
  State<SnakesSlitherApp> createState() => _SnakesSlitherAppState();
}

class _SnakesSlitherAppState extends State<SnakesSlitherApp> {
  final GoRouter _router = buildRouter();
  late final AudioService _audio = widget.audio ?? (AudioService()..init());
  late final Analytics _analytics = widget.analytics ?? Analytics(store: widget.store);

  /// Kept here so a review written offline can be sent once Firebase starts.
  late final ReviewCubit _review = ReviewCubit(
    widget.store,
    allowed: () => _ranksAllowed,
    upload: ReviewService.upload,
  )..onTrack = _analytics.log;

  // Consent inputs: "Share diagnostics" (Settings) and the age gate.
  bool _diagnostics = true;
  late bool _ageGateDone = ComplianceCubit(widget.store).state.ageGateDone;

  /// Analytics waits for the age gate; with diagnostics off nothing leaves.
  void _applyConsent() {
    final on = _diagnostics && _ageGateDone;
    if (_ageGateDone || !_diagnostics) _analytics.setCollection(enabled: on);
    FirebaseServices.setConsent(diagnostics: _diagnostics, analytics: on);
  }

  late final GamesService _games =
      widget.games ?? (PlatformGamesService.configured ? PlatformGamesService() : LocalGamesService());

  late final PerfSettings _perf = widget.perf ?? PerfSettings(widget.store);
  late final IntroMode _intro = _introMode();

  /// The intro lands on Home, so on first run it waits until the age
  /// question is answered instead of playing behind it.
  late bool _introAllowed = ComplianceCubit.readFrom(widget.store).ageGateDone;

  /// Completes when Android first shows the game; the intro waits for it so it
  /// does not play unseen behind the system splash.
  final _onScreen = Completer<void>();

  /// Set once the intro has run, so a cloud restore (which builds the app tree
  /// again) does not play it a second time.
  bool _introPlayed = false;

  /// Full intro on every cold start, a plain fade when motion is reduced.
  IntroMode _introMode() {
    final reduced =
        SettingsCubit(widget.store).state.reducedMotion ||
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    return reduced ? IntroMode.fade : IntroMode.full;
  }

  late final AdsService _adsService = widget.ads ?? (hasMobileAds ? AdMobService() : FakeAdsService());

  late final _MemoryObserver _memory = _MemoryObserver(_onMemoryPressure);

  /// Low memory: drop decoded images first.
  void _onMemoryPressure() {
    PaintingBinding.instance.imageCache.clear();
    AppLogger.instance.warn('perf', LogCodes.perfMemoryPressure, 'memory pressure, image cache cleared');
  }

  /// Low tier and Battery Saver show Pip's still pictures.
  void _applyPip(SettingsData s) =>
      PipView.stillOnly = _perf.profile(batterySaver: s.batterySaver).tier == DeviceTier.low;

  IapCubit? _iap;

  late final ReminderService _reminderService =
      widget.reminders ?? (widget.startServices && LocalReminders.available ? LocalReminders() : NoReminders());
  ReminderCubit? _reminders;
  bool _introDone = false;

  /// Reminders are only touched while the game is really on screen.
  void _remindersVisible() {
    if (!_introDone || WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    unawaited(_reminders?.onVisible());
  }

  final _openedReminders = <String>{};

  /// A tapped reminder opens the Daily. Android reports the same tap again on
  /// every return, so each one counts once.
  void _onReminderOpened(String payload) {
    if (!_openedReminders.add(payload)) return;
    _analytics.log('reminder_open', {'kind': payload.split('|').first});
    final c = _router.routerDelegate.navigatorKey.currentContext;
    if (c == null || c.read<UpdateCubit>().state.forced) return;
    // A board in play is never thrown away.
    final at = _router.routerDelegate.currentConfiguration.uri.path;
    if (at.startsWith('/play') || at.startsWith('/rush') || at == '/daily/play') return;
    _router.go('/daily');
  }

  /// Lives above the save-backed cubits so it survives a cloud restore.
  late final AccountCubit _account = AccountCubit(
    widget.store,
    widget.cloud ?? (widget.startServices ? FirebaseCloudBackend() : NoCloudBackend()),
    allowed: () => _ranksAllowed,
    onRestored: _reloadSave,
  );

  /// Bumped after a cloud restore: every save-backed cubit is built again
  /// from the restored save.
  int _saveGeneration = 0;

  Future<void> _reloadSave() async {
    if (!mounted) return;
    _router.go('/');
    setState(() => _saveGeneration++);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _router.routerDelegate.navigatorKey.currentContext;
      if (c == null) return;
      final text = AppLocalizations.of(c)?.cloudRestored;
      if (text != null) ScaffoldMessenger.maybeOf(c)?.showSnackBar(SnackBar(content: Text(text)));
    });
  }

  /// Quiet Play Games link once Firebase is up and Play Games had its go.
  Future<void> _startAccount(Future<bool> gamesSignIn) async {
    await gamesSignIn;
    if (widget.cloud == null) await FirebaseServices.whenStarted;
    if (mounted) await _account.start();
  }

  void _showConflict(CloudSave cloud) {
    final c = _router.routerDelegate.navigatorKey.currentContext;
    if (c == null) return;
    final p = ProgressCubit(widget.store).state;
    showDialog<void>(
      context: c,
      barrierDismissible: false,
      builder: (d) => CloudConflictDialog(
        device: SaveSummaryData(
          level: p.highestCleared,
          stars: p.totalStars(),
          coins: WalletCubit(widget.store).state.coins,
        ),
        cloud: SaveSummaryData(level: cloud.highestCleared, stars: cloud.totalStars, coins: cloud.coins),
        onKeepDevice: () {
          Navigator.pop(d);
          unawaited(_account.resolveConflict(keepCloud: false));
        },
        onKeepCloud: () {
          Navigator.pop(d);
          unawaited(_account.resolveConflict(keepCloud: true));
        },
      ),
    );
  }

  /// Saves reach disk before the OS may kill a backgrounded app. Coming
  /// back, day-based features look at the date again.
  late final AppLifecycleListener _life = AppLifecycleListener(
    onPause: _toBackground,
    onHide: _toBackground,
    onResume: () {
      _checkDay(force: true);
      // A payment may have finished, or the network come back, meanwhile.
      unawaited(_iap?.refresh());
      _remindersVisible();
    },
  );

  Future<void> _toBackground() async {
    await widget.store.flush();
    await _account.flush();
  }

  @override
  void initState() {
    super.initState();
    _life;
    _applyPip(SettingsCubit(widget.store).state);
    WidgetsBinding.instance.addObserver(_memory);
    LaunchInfo.channel.setMethodCallHandler((call) async {
      if (call.method == 'memoryPressure') _onMemoryPressure();
      if (call.method == 'uiShown' && !_onScreen.isCompleted) _onScreen.complete();
    });
    // Stage A (light): logging & Remote Config after Frame 1.
    // Stage B (heavy): ads, board art & Games sign-in wait until the
    // intro finishes or 2,800 ms elapses so the intro never janks.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.startServices) _startServices();
    });
    if (widget.startServices) {
      // Counted from when Android shows the game, so it still lands after the intro.
      _onScreen.future.timeout(const Duration(seconds: 3), onTimeout: () {}).then((_) {
        if (mounted && !_stageBStarted) _stageBTimer = Timer(const Duration(milliseconds: 2800), _runStageB);
      });
    } else {
      _stageBTimer = Timer(const Duration(milliseconds: 2800), _runStageB);
    }
    _dayTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkDay());
  }

  /// Day-based features read "today" once; this tells them when local
  /// midnight passes or the app comes back after a while.
  Timer? _dayTimer;
  String? _lastDayKey;
  final _dayRefreshers = <void Function()>[];

  void _checkDay({bool force = false}) {
    final now = (widget.clock ?? SystemClock()).now();
    final key = TimeGuard.keyOf(now);
    if (!force && key == _lastDayKey) return;
    _lastDayKey = key;
    for (final r in _dayRefreshers) {
      r();
    }
  }

  /// Log file and Firebase start after Home is on screen, never before it.
  Future<void> _startServices() async {
    try {
      final dir = await getApplicationSupportDirectory();
      AppLogger.instance.attachSink(LogFileSink(directory: Directory('${dir.path}/logs')));
    } catch (_) {}
    AppLogger.instance.attachSink(AnalyticsErrorSink(_analytics));
    _analytics.setUserProperty('device_tier', _perf.tier.name);
    await FirebaseServices.start(
      store: widget.store,
      analytics: _analytics,
      diagnostics: _diagnostics,
      analyticsOn: _diagnostics && _ageGateDone,
    );
    unawaited(_review.retryPending());
    if (LeaderboardService.isSupported && _ranksAllowed) {
      final p = ProgressCubit(widget.store).state;
      final streakDays = widget.store.read('streak')?.intAt('totalStreakDays') ?? 0;
      unawaited(
        LeaderboardService.syncEntry(
          highestLevel: p.highestCleared,
          totalStars: p.totalStars(),
          streakDays: streakDays,
        ),
      );
    }
  }

  bool get _ranksAllowed => ComplianceCubit.readFrom(widget.store).onlineRanksAllowed;

  Future<void> _syncLeaderboard(ProgressState p, StreakState s) async {
    if (!_ranksAllowed) return;
    await LeaderboardService.syncEntry(
      highestLevel: p.highestCleared,
      totalStars: p.totalStars(),
      streakDays: s.totalStreakDays,
    );
  }

  /// Clock moved back (anti-cheat lock), in whole hours.
  void _onTimeTravel(Duration back) => _analytics.log('time_lock', {'delta_h': back.inHours});

  Timer? _stageBTimer;
  bool _stageBStarted = false;

  void _runStageB() {
    if (_stageBStarted || !mounted) return;
    _stageBStarted = true;
    _stageBTimer?.cancel();
    BoardArt.load();
    if (widget.startServices || widget.cloud != null) {
      unawaited(_startAccount(_games.signIn()));
    } else {
      _games.signIn();
    }
    final c = ComplianceCubit(widget.store).state;
    if (c.ageGateDone) startAds(underAge: c.underAge);
  }

  /// After the intro: start Stage B heavy work and tell the player if the save had to be restored.
  void _onIntroDone() {
    _runStageB();
    _introDone = true;
    _introPlayed = true;
    _remindersVisible();
    if (!widget.store.restoredFromBackup) return;
    final c = _router.routerDelegate.navigatorKey.currentContext;
    if (c == null) return;
    final text = AppLocalizations.of(c)?.restoredFromBackup;
    if (text == null) return;
    ScaffoldMessenger.maybeOf(c)?.showSnackBar(SnackBar(content: Text(text)));
  }

  /// Consent, then ads. Runs once, after the age gate.
  void startAds({required bool underAge}) {
    _ageGateDone = true;
    _analytics.setChildDirected(underAge);
    _analytics.setUserProperty('audience', underAge ? 'child' : 'general');
    _applyConsent();
    _account.refreshAvailability();
    _adsService.start(childDirected: underAge);
  }

  bool _consentApplied = false;

  void _syncAudio(SettingsData s) {
    _audio.soundEnabled = s.sound;
    _audio.musicEnabled = s.music;
    _audio.haptics.enabled = s.haptics;
    if (_diagnostics != s.shareDiagnostics || !_consentApplied) {
      _diagnostics = s.shareDiagnostics;
      _consentApplied = true;
      _applyConsent();
    }
  }

  @override
  void dispose() {
    _review.close();
    _stageBTimer?.cancel();
    _dayTimer?.cancel();
    _life.dispose();
    WidgetsBinding.instance.removeObserver(_memory);
    _audio.dispose();
    _account.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(value: widget.levels),
      RepositoryProvider.value(value: widget.store),
      RepositoryProvider.value(value: _perf),
      RepositoryProvider.value(value: _audio),
      RepositoryProvider.value(value: _analytics),
      RepositoryProvider.value(value: _games),
      RepositoryProvider<StoreService>(
        create: (_) => widget.storeService ?? (useFakeStore ? FakeStoreService() : PlatformStoreService()),
      ),
      RepositoryProvider<AdsService>(create: (_) => _adsService),
      RepositoryProvider(
        create: (_) => TimeGuard(widget.store, widget.clock ?? SystemClock(), onTimeTravel: _onTimeTravel),
      ),
    ],
    child: BlocProvider.value(
      value: _account,
      child: MultiBlocProvider(
        key: ValueKey(_saveGeneration),
        providers: [
          BlocProvider(create: (_) => ComplianceCubit(widget.store)),
          BlocProvider(create: (_) => ProgressCubit(widget.store)),
          BlocProvider(create: (_) => WalletCubit(widget.store)..onTrack = _analytics.log),
          BlocProvider(create: (_) => SettingsCubit(widget.store)),
          BlocProvider.value(value: _review),
          BlocProvider(create: (_) => UpdateCubit()..onTrack = _analytics.log),
          BlocProvider(
            create: (_) => TutorialCubit(widget.store)..onStep = (s) => _analytics.log('ftue_step', {'step': s}),
          ),
          BlocProvider(
            create: (c) => AdsCubit(widget.store, c.read<AdsService>(), c.read<TimeGuard>())..onTrack = _analytics.log,
          ),
          BlocProvider(
            create: (c) => ShopCubit(
              widget.store,
              c.read<TimeGuard>(),
              c.read<WalletCubit>(),
              c.read<ProgressCubit>(),
              c.read<AdsCubit>(),
            ),
          ),
          BlocProvider(
            create: (c) => WheelCubit(
              widget.store,
              c.read<TimeGuard>(),
              c.read<WalletCubit>(),
              c.read<ProgressCubit>(),
              c.read<AdsCubit>(),
            )..onTrack = _analytics.log,
          ),
          BlocProvider(
            lazy: false,
            create: (c) {
              final iap = IapCubit(
                widget.store,
                c.read<StoreService>(),
                widget.verifier ??
                    (useFakeStore
                        ? TrustingVerifier()
                        : defaultVerifier(appCheckToken: FirebaseServices.appCheckToken)),
                c.read<TimeGuard>(),
                c.read<WalletCubit>(),
                c.read<ProgressCubit>(),
                c.read<AdsCubit>(),
                onTrack: _analytics.log,
              );
              // The store connects after the first frame, never before it.
              WidgetsBinding.instance.addPostFrameCallback((_) => iap.init());
              _iap = iap;
              return iap;
            },
          ),
          BlocProvider(
            create: (c) =>
                StreakCubit(widget.store, c.read<TimeGuard>(), c.read<WalletCubit>(), c.read<AdsCubit>())
                  ..onTrack = _analytics.log,
          ),
          BlocProvider(
            create: (c) => DailyCubit(
              widget.store,
              c.read<TimeGuard>(),
              c.read<ProgressCubit>(),
              c.read<WalletCubit>(),
              c.read<StreakCubit>(),
            ),
          ),
          BlocProvider(
            lazy: false,
            create: (c) {
              final l = lookupAppLocalizations(const Locale('en'));
              return _reminders =
                  ReminderCubit(
                      widget.store,
                      _reminderService,
                      c.read<TimeGuard>(),
                      c.read<DailyCubit>(),
                      c.read<StreakCubit>(),
                      c.read<ComplianceCubit>(),
                      texts: (r) => reminderTexts(l, r),
                      channelName: () => l.dailyReminders,
                    )
                    ..onTrack = _analytics.log
                    ..onOpen = _onReminderOpened;
            },
          ),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<ComplianceCubit, ComplianceState>(
              listenWhen: (a, b) => !a.ageGateDone && b.ageGateDone,
              listener: (_, c) {
                _analytics.log('consent_result', {'age_group': c.underAge ? 'under_13' : '13_plus'});
                startAds(underAge: c.underAge);
                setState(() => _introAllowed = true);
                _remindersVisible();
              },
            ),
            BlocListener<IapCubit, IapState>(
              listenWhen: (a, b) => a.granted.isEmpty != b.granted.isEmpty,
              listener: (_, i) => _analytics.setUserProperty('payer', i.granted.isEmpty ? 'no' : 'yes'),
            ),
            BlocListener<AdsCubit, AdsState>(
              listenWhen: (a, b) => a.vipActiveUntil != b.vipActiveUntil,
              listener: (c, _) => _analytics.setUserProperty('vip', c.read<AdsCubit>().vipActive ? 'yes' : 'no'),
            ),
            BlocListener<SettingsCubit, SettingsData>(
              // Saved settings apply from the first frame, then on every change.
              listenWhen: (_, _) => true,
              listener: (_, s) {
                _syncAudio(s);
                _applyPip(s);
              },
            ),
            BlocListener<ProgressCubit, ProgressState>(
              listenWhen: (a, b) => a.highestCleared != b.highestCleared || a.bestStars != b.bestStars,
              listener: (c, p) {
                _analytics.setUserProperty('level_band', Analytics.levelBand(p.highestCleared));
                _games.submit(Board.highestLevel, p.highestCleared);
                _games.submit(Board.totalStars, p.totalStars());
                unawaited(_syncLeaderboard(p, c.read<StreakCubit>().state));
                unawaited(_account.backup());
              },
            ),
            BlocListener<StreakCubit, StreakState>(
              listenWhen: (a, b) => a.totalStreakDays != b.totalStreakDays,
              listener: (c, s) {
                _games.submit(Board.streakDays, s.totalStreakDays);
                unawaited(_syncLeaderboard(c.read<ProgressCubit>().state, s));
                unawaited(_account.backup());
              },
            ),
            BlocListener<AccountCubit, AccountState>(
              listenWhen: (a, b) => a.conflict == null && b.conflict != null,
              listener: (_, a) => _showConflict(a.conflict!),
            ),
          ],
          child: _InitialSync(
            onReady: (s, c) {
              _syncAudio(s);
              _dayRefreshers
                ..clear()
                ..addAll([
                  c.read<DailyCubit>().refresh,
                  c.read<StreakCubit>().refresh,
                  c.read<WheelCubit>().refreshDay,
                  c.read<ShopCubit>().refreshDay,
                ]);
              _lastDayKey = TimeGuard.keyOf((widget.clock ?? SystemClock()).now());
              // After a cloud restore the new save gets its own plan.
              _remindersVisible();
            },
            child: UiFeedbackScope(
              feedback: _audio,
              child: TapLoggerScope(
                child: MaterialApp.router(
                  title: 'Snakes Slither',
                  debugShowCheckedModeBanner: false,
                  theme: buildAppTheme(),
                  routerConfig: _router,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localizationsDelegates: AppLocalizations.localizationsDelegates,
                  builder: (context, child) => !_introAllowed
                      ? child ?? const SizedBox.shrink()
                      : JungleDawnIntro(
                          mode: _intro,
                          shown: widget.startServices ? _onScreen.future : null,
                          alreadyPlayed: _introPlayed,
                          screenHeightPx: widget.screenHeightPx,
                          playKey: AppKeys.homePlay,
                          particles: QualityProfile.of(_perf.tier).introParticles,
                          lowTier:
                              _perf.profile(batterySaver: context.read<SettingsCubit>().state.batterySaver).tier ==
                              DeviceTier.low,
                          onJank: (ms) => AppLogger.instance.warn(
                            'perf',
                            LogCodes.perfIntroJankGuard,
                            'intro jank guard',
                            {'ms': ms, 'tier': _perf.tier.name},
                          ),
                          onDone: _onIntroDone,
                          child: child ?? const SizedBox.shrink(),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _InitialSync extends StatefulWidget {
  const _InitialSync({required this.onReady, required this.child});
  final void Function(SettingsData, BuildContext) onReady;
  final Widget child;
  @override
  State<_InitialSync> createState() => _InitialSyncState();
}

class _InitialSyncState extends State<_InitialSync> {
  @override
  void initState() {
    super.initState();
    widget.onReady(context.read<SettingsCubit>().state, context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// AdMob exists only in the Android and iOS apps.
bool get hasMobileAds =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

class _MemoryObserver with WidgetsBindingObserver {
  _MemoryObserver(this.onPressure);
  final VoidCallback onPressure;
  @override
  void didHaveMemoryPressure() => onPressure();
}

/// Shown when the save or the level file can't be loaded at launch.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Builder(
      builder: (c) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              AppLocalizations.of(c)?.startupFailed ?? 'The game could not start. Please close it and try again.',
              textAlign: TextAlign.center,
              style: AppText.ui(18),
            ),
          ),
        ),
      ),
    ),
  );
}
