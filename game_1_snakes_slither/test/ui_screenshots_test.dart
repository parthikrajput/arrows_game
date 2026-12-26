// Renders every Phase 1 screen with sample data to PNG files, to compare
// against the UI canvas. Skipped unless UI_SHOTS points at an output folder:
//   UI_SHOTS=/tmp/shots flutter test test/ui_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/data/level_repository.dart';
import 'package:snakes_slither/features/gameplay/board_geometry.dart';
import 'package:snakes_slither/models/leaderboard_entry.dart';
import 'package:snakes_slither/services/ads_service.dart';
import 'package:snakes_slither/ui/board/board_art.dart';
import 'package:snakes_slither/ui/board/board_canvas.dart';
import 'package:snakes_slither/ui/intro/jungle_dawn.dart';
import 'package:snakes_slither/ui/l10n.dart';
import 'package:snakes_slither/ui/popups/popups.dart';
import 'package:snakes_slither/ui/popups/review_popup.dart';
import 'package:snakes_slither/ui/popups/update_popup.dart';
import 'package:snakes_slither/ui/popups/tutorial_popups.dart';
import 'package:snakes_slither/ui/screens/daily_screen.dart';
import 'package:snakes_slither/ui/screens/gameplay_screen.dart';
import 'package:snakes_slither/ui/screens/home_screen.dart';
import 'package:snakes_slither/ui/screens/leaderboards_screen.dart';
import 'package:snakes_slither/ui/screens/level_map_screen.dart';
import 'package:snakes_slither/ui/screens/phase_complete_screen.dart';
import 'package:snakes_slither/ui/screens/rush_screen.dart';
import 'package:snakes_slither/ui/screens/settings_screen.dart';
import 'package:snakes_slither/ui/screens/shop_screen.dart';
import 'package:snakes_slither/ui/screens/vip_screen.dart';
import 'package:snakes_slither/ui/screens/wheel_screen.dart';
import 'package:snakes_slither/ui/widgets/art.dart';
import 'package:snakes_slither/ui/widgets/common.dart';
import 'package:snakes_slither/ui/theme/tokens.dart';

final _out = Platform.environment['UI_SHOTS'];
final _w = double.tryParse(Platform.environment['UI_SHOTS_WIDTH'] ?? '') ?? 390;

/// UI_SHOTS_HEIGHT and UI_SHOTS_DPR set the screen height and sharpness, e.g. for
/// tablet-sized or full-resolution store screenshots.
final _h = double.tryParse(Platform.environment['UI_SHOTS_HEIGHT'] ?? '') ?? 844;
final _dpr = double.tryParse(Platform.environment['UI_SHOTS_DPR'] ?? '') ?? 2;

/// UI_SHOTS_LOCALE=gu (or hi) renders the screens in that language.
final _locale = Locale(Platform.environment['UI_SHOTS_LOCALE'] ?? 'en');

void main() {
  setUpAll(() async {
    if (_out == null) return;
    for (final (family, files) in [
      ('SourceSerif4', ['SourceSerif4-Bold']),
      ('Roboto', ['Roboto-Medium', 'Roboto-Bold']),
      ('NotoSansGujarati', ['NotoSansGujarati-Medium', 'NotoSansGujarati-Bold']),
      ('NotoSansDevanagari', ['NotoSansDevanagari-Medium', 'NotoSansDevanagari-Bold']),
      ('NotoSerifGujarati', ['NotoSerifGujarati-Bold']),
      ('NotoSerifDevanagari', ['NotoSerifDevanagari-Bold']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
      }
      await loader.load();
    }
    await BoardArt.load();
  });

  final repo = LevelRepository.fromJsonString(File(LevelRepository.sourcePath).readAsStringSync());
  const nop = _nop;

  Widget board(int level, {int? hint, PreviewData? preview, bool hammer = false, bool golden = false}) => LayoutBuilder(
    builder: (_, box) {
      final b = repo.load(level).board;
      final g = BoardGeometry.fit(columns: b.width, rows: b.height, avail: box.biggest);
      return SizedBox.fromSize(
        size: g.size,
        child: BoardCanvas(
          golden: golden,
          data: BoardViewData(
            board: b,
            motion: null,
            hintSnakeId: hint,
            preview: preview,
            hammerMode: hammer,
            colourBlind: false,
            reducedMotion: true,
          ),
          geometry: g,
          onMotionDone: (_) {},
        ),
      );
    },
  );

  List<BoosterButtonData> boosters(int level, {Booster? active}) => [
    for (final (b, unlock, count) in [(Booster.hint, 3, 2), (Booster.shield, 15, 1), (Booster.hammer, 25, 0)])
      BoosterButtonData(
        booster: b,
        count: count,
        locked: level < unlock,
        unlockLevel: unlock,
        used: 0,
        cap: 3,
        enabled: true,
        active: active == b,
      ),
  ];

  Widget game(
    int level, {
    bool hard = false,
    Widget? overlay,
    int hearts = 3,
    int? hint,
    PreviewData? preview,
    bool hammer = false,
    int shield = 0,
  }) => Stack(
    children: [
      GameplayScreen(
        hud: HudData(
          level: level,
          isHard: hard,
          hearts: hearts,
          maxHearts: 3,
          shieldCharges: shield,
          moves: 3,
          coins: 1250,
        ),
        boosters: boosters(
          level == 19 && hammer ? 30 : level,
          active: hammer
              ? Booster.hammer
              : hint != null
              ? Booster.hint
              : null,
        ),
        board: board(level, hint: hint, preview: preview, hammer: hammer),
        hammerMode: hammer,
        onPause: nop,
        onBooster: (_) {},
        onCancelHammer: nop,
      ),
      if (overlay != null) ...[const ModalBarrier(color: AppColors.scrim), overlay],
    ],
  );

  const settings = SettingsData(sound: true, music: true, haptics: false, colourBlind: false, reducedMotion: false);
  final l19 = repo.load(19).board;
  final red = l19.snakes.values.firstWhere((s) => s.color == SnakeColor.red);

  final shots = <String, Widget>{
    'home': HomeScreen(
      data: const HomeData(coins: 1250, nextLevel: 37, allCleared: false, wheelUnlocked: true, freeSpinReady: true),
      onPlay: nop,
      onOpenMap: nop,
      onOpenSettings: nop,
      onOpenShop: nop,
      onOpenWheel: nop,
    ),
    'map': LevelMapScreen(
      nodes: [
        for (var n = 1; n <= 44; n++)
          LevelNodeData(
            number: n,
            state: n < 37
                ? NodeState.cleared
                : n == 37
                ? NodeState.current
                : NodeState.locked,
            stars: n < 37 ? (n % 3) + 1 : 0,
            isHard: n == 39 || n == 29,
            isIntro: n == 41,
          ),
      ],
      onLevelTap: (_) {},
      onBack: nop,
      currentReward: 20,
    ),
    // The ad strip from Level 11 on; grey stands in for the ad.
    'ads_home': HomeScreen(
      data: const HomeData(coins: 1250, nextLevel: 37, allCleared: false, wheelUnlocked: true, freeSpinReady: true),
      onPlay: nop,
      onOpenMap: nop,
      onOpenSettings: nop,
      onOpenShop: nop,
      onOpenWheel: nop,
      banner: const SizedBox.expand(child: ColoredBox(color: Colors.grey)),
      bannerHeight: bannerReserveFor(_w),
    ),
    'ads_map': LevelMapScreen(
      nodes: [
        for (var n = 1; n <= 44; n++)
          LevelNodeData(
            number: n,
            state: n < 12
                ? NodeState.cleared
                : n == 12
                ? NodeState.current
                : NodeState.locked,
            stars: n < 12 ? 3 : 0,
            isHard: false,
          ),
      ],
      onLevelTap: (_) {},
      onBack: nop,
      currentReward: 20,
      banner: const SizedBox.expand(child: ColoredBox(color: Colors.grey)),
      bannerHeight: bannerReserveFor(_w),
    ),
    'ads_none_loaded': game(
      12,
      overlay: LevelCompletePopup(
        data: const LevelCompleteData(
          level: 12,
          stars: 3,
          clearCoins: 20,
          starBonus: 20,
          canDouble: true,
          doubled: false,
          hasNext: true,
        ),
        adBusy: false,
        adAvailable: false,
        onDouble: nop,
        onNext: nop,
        onMap: nop,
      ),
    ),
    'play_l12': game(12),
    'play_l19_hard': game(19, hard: true, shield: 2),
    // One board per mechanic group, to check the obstacle art.
    for (final n in [31, 41, 61, 81, 91, 92, 101, 131, 161, 191, 251, 261, 291, 321, 341, 351, 401, 491, 500])
      'mech_l$n': game(n),
    'preview': game(
      19,
      hard: true,
      preview: PreviewData(
        snakeId: red.id,
        lane: const LaneTrace(cells: [Cell(3, 1)], blocker: Cell(4, 1)),
      ),
    ),
    'hint': game(19, hard: true, hint: l19.snakes.values.firstWhere((s) => s.color == SnakeColor.green).id),
    'hammer': game(19, hard: true, hammer: true),
    'pause': game(
      12,
      overlay: PausePopup(settings: settings, onResume: nop, onRestart: nop, onMap: nop, onHome: nop, onToggle: (_) {}),
    ),
    'second_chance': game(
      19,
      hearts: 0,
      overlay: SecondChancePopup(
        data: const SecondChanceData(
          adAvailable: true,
          adUsedForLevel: false,
          refillsLeft: 2,
          refillCost: 120,
          coins: 1250,
        ),
        paused: true,
        onWatchAd: nop,
        onRefill: nop,
        onDecline: nop,
      ),
    ),
    'failed': game(
      19,
      hearts: 0,
      overlay: LevelFailedPopup(onRetry: nop, onHome: nop),
    ),
    'stuck': game(197, overlay: StuckSheet(onRestart: nop, onHome: nop)),
    'complete': game(
      12,
      overlay: LevelCompletePopup(
        data: const LevelCompleteData(
          level: 12,
          stars: 3,
          clearCoins: 20,
          starBonus: 20,
          canDouble: true,
          doubled: false,
          hasNext: true,
        ),
        adBusy: false,
        onDouble: nop,
        onNext: nop,
        onMap: nop,
      ),
    ),
    'mini_shop': game(
      19,
      overlay: MiniShopSheet(
        data: const MiniShopData(booster: Booster.hint, singlePrice: 60, packPrice: 150, coins: 1250),
        onBuySingle: nop,
        onBuyPack: nop,
        onClose: nop,
      ),
    ),
    'gift': game(
      20,
      overlay: GiftBasketPopup(
        data: const GiftBasketData(level: 20, coins: 100, boosters: {Booster.hint: 1}, isChest: false),
        onCollect: nop,
      ),
    ),
    'shop': ShopScreen(
      data: ShopData(
        coins: 1250,
        tiles: [
          for (final (b, q, p, u) in [
            (Booster.hint, 1, 60, 3),
            (Booster.hint, 3, 150, 3),
            (Booster.shield, 1, 80, 15),
            (Booster.shield, 3, 200, 15),
            (Booster.hammer, 1, 100, 25),
            (Booster.hammer, 3, 250, 25),
          ])
            ShopTileData(booster: b, quantity: q, price: p, locked: 18 < u, unlockLevel: u, affordable: true),
        ],
        freeCoinsLeft: 3,
        freeCoinsAmount: 50,
        adAvailable: true,
        busy: false,
        vipActive: false,
        storeAvailable: false,
      ),
      onBuy: (_) {},
      onFreeCoins: nop,
      onBack: nop,
    ),
    'wheel': WheelScreen(
      data: const WheelData(
        segments: [
          WheelSegmentData(label: '20 coins', odds: .3, coins: 20),
          WheelSegmentData(label: '50 coins', odds: .25, coins: 50),
          WheelSegmentData(label: '100 coins', odds: .15, coins: 100),
          WheelSegmentData(label: '75 coins', odds: .12, coins: 75),
          WheelSegmentData(label: 'Firefly', odds: .1, booster: Booster.hint),
          WheelSegmentData(label: 'Shell', odds: .05, booster: Booster.shield),
          WheelSegmentData(label: 'Hammer', odds: .025, booster: Booster.hammer),
          WheelSegmentData(label: '500 coins', odds: .005, coins: 500),
        ],
        freeAvailable: true,
        adAvailable: true,
        freeUsed: false,
        adUsed: false,
        timeLocked: false,
        busy: false,
        prizeIndex: null,
        spinSeq: 0,
      ),
      onSpinFree: nop,
      onSpinAd: nop,
      onBack: nop,
    ),
    'settings': SettingsScreen(settings: settings, onToggle: (_) {}, onBack: nop),
    'review': game(
      12,
      overlay: ReviewPopup(onSubmit: (_, _) {}, onNotNow: nop, onDone: nop),
    ),
    'review_rated': game(
      12,
      overlay: ReviewPopup(initialRating: 4, onSubmit: (_, _) {}, onNotNow: nop, onDone: nop),
    ),
    'review_thanks': game(
      12,
      overlay: ReviewPopup(initialRating: 4, initialSent: true, onSubmit: (_, _) {}, onNotNow: nop, onDone: nop),
    ),

    'daily': DailyScreen(
      data: const DailyData(
        dayTitle: 'Day 3',
        modifierLabel: 'Speedy Snakes',
        modifierDescription: 'Snakes slide 30% faster today!',
        currentStreakDays: 5,
        currentCycleDay: 3,
        completedToday: false,
        saverAvailable: true,
        saverStatus: 'Ready',
        trophyTierLabel: 'Gold',
        timeLeft: '12h 30m',
        ladderCoins: [50, 75, 100, 125, 150, 200, 300],
      ),
      onPlay: nop,
      onBack: nop,
      onOpenSaver: nop,
    ),
    'leaderboards': LeaderboardsScreen(
      highestLevel: 37,
      totalStars: 98,
      streakDays: 5,
      online: true,
      onOpenBoard: (_) {},
      onBack: nop,
      entries: [
        const LeaderboardEntry(
          uid: '1',
          playerName: 'Aarav',
          snakeColor: 'green',
          highestLevel: 245,
          totalStars: 680,
          streakDays: 28,
        ),
        const LeaderboardEntry(
          uid: '2',
          playerName: 'Priya',
          snakeColor: 'red',
          highestLevel: 210,
          totalStars: 590,
          streakDays: 21,
        ),
        const LeaderboardEntry(
          uid: '3',
          playerName: 'Kabir',
          snakeColor: 'purple',
          highestLevel: 188,
          totalStars: 520,
          streakDays: 18,
        ),
        for (var i = 4; i <= 50; i++)
          LeaderboardEntry(
            uid: '$i',
            playerName: i == 18 ? 'You' : 'Explorer $i',
            snakeColor: LeaderboardEntry.validSnakeColors[i % LeaderboardEntry.validSnakeColors.length],
            highestLevel: (180 - i * 3).clamp(1, 500),
            totalStars: (500 - i * 8).clamp(3, 1500),
            streakDays: (30 - (i ~/ 2)).clamp(1, 100),
            isCurrentUser: i == 18,
          ),
      ],
      currentUserRank: 18,
    ),
    'phase_complete': PhaseCompleteScreen(stars: 1420, maxStars: 1500, onReplay: nop, onHome: nop),
    'rush': RushScreen(
      data: const RushData(
        afterLevel: 10,
        total: 12,
        cleared: 5,
        coins: 1250,
        msLeft: 18500,
        seconds: 30,
        countdown: 0,
        playing: true,
        perSnake: 15,
        fullClearBonus: 100,
      ),
      board: board(12, golden: true),
      onSkip: nop,
    ),
    'vip': VipScreen(price: '₹199', active: false, busy: false, onSubscribe: nop, onRestore: nop, onBack: nop),
    'tutorial_tip': Stack(
      children: [
        game(12),
        const TutorialTip(
          data: TutorialTipData(id: '1_tap_to_slither', level: 1, title: 'Tap to slither', body: 'Tap the snake.'),
          onGotIt: _nop,
        ),
      ],
    ),
    'intro_card': game(
      31,
      overlay: const PopupScrim(
        child: MechanicIntroCard(
          data: MechanicIntroData(type: 'M005', level: 81, name: 'Flower', rule: 'Flowers change the colour.'),
          onGotIt: _nop,
        ),
      ),
    ),
    'daily_result': DailyResultPopup(
      data: const DailyResultData(
        dayTitle: 'Friday · Speedy Snakes',
        stars: 3,
        moves: 14,
        parMoves: 12,
        streakDay: 4,
        streakCoins: 150,
        stampedDate: '7 Nov',
        tomorrowRewardText: 'Tomorrow: Day 5 · 150 coins',
        nextDailyTimeLeft: '6h 12m',
      ),
      onCollect: nop,
    ),
    'streak_saver': StreakSaverDialog(
      data: const StreakSaverData(
        currentStreakDays: 5,
        nextDayNumber: 6,
        nextDayCoins: 200,
        nextDayBoosterText: ' + 1 Glow Firefly',
        canAffordCoins: true,
        adAvailable: true,
      ),
      onWatchAd: nop,
      onSaveWithCoins: nop,
      onDecline: nop,
    ),
    'rush_intro': RushIntroPopup(
      data: const RushData(
        afterLevel: 10,
        total: 12,
        cleared: 0,
        coins: 0,
        msLeft: 30000,
        seconds: 30,
        countdown: 0,
        playing: false,
        perSnake: 15,
        fullClearBonus: 100,
      ),
      onStart: nop,
      onSkip: nop,
    ),
    'rush_results': RushResultsPopup(
      data: const RushResultData(cleared: 12, total: 12, snakeCoins: 180, bonus: 100, msLeft: 4200, nextLevel: 11),
      onContinue: nop,
      onMap: nop,
    ),
    'starter_pack': StarterPackPopup(
      data: const StarterOfferData(
        productId: 'starter',
        price: '₹20',
        coins: 1000,
        boosters: {Booster.hint: 3, Booster.shield: 2, Booster.hammer: 2},
        timeLeft: '47:58:12',
      ),
      onBuy: nop,
      onClose: nop,
    ),
  };

  for (final forced in [false, true]) {
    shots[forced ? 'update_forced' : 'update'] = Stack(
      children: [
        shots['home']!,
        const ModalBarrier(color: AppColors.scrim),
        UpdatePopup(forced: forced, onUpdate: nop, onLater: nop),
      ],
    );
  }

  for (final e in shots.entries) {
    testWidgets('screenshot ${e.key}', skip: _out == null, (t) async {
      t.view.physicalSize = Size(_w * _dpr, _h * _dpr);
      t.view.devicePixelRatio = _dpr;
      t.view.padding = FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
      addTearDown(t.view.reset);
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            locale: _locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: e.value,
          ),
        ),
      );
      await t.runAsync(() async {
        for (final el in find.byType(Image).evaluate().toList()) {
          if (!el.mounted) continue;
          await precacheImage((el.widget as Image).image, el);
        }
        for (final el in find.byType(DecoratedBox).evaluate().toList()) {
          if (!el.mounted) continue;
          final d = (el.widget as DecoratedBox).decoration;
          if (d is BoxDecoration && d.image != null) await precacheImage(d.image!.image, el);
        }
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump(const Duration(seconds: 2));
      await t.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: _dpr);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(_out!).createSync(recursive: true);
        File('$_out/${e.key}.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }

  testWidgets('screenshot intro frames', skip: _out == null, (t) async {
    t.view.physicalSize = Size(_w * 2, 844 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    // An animated picture only moves on while frames are pumped, so waiting
    // for one hangs: show Pip's still pictures and load everything first.
    PipView.stillOnly = true;
    addTearDown(() => PipView.stillOnly = false);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      final ctx = t.element(find.byType(SizedBox));
      for (final f in Directory('assets/images').listSync(recursive: true).whereType<File>()) {
        if (f.path.endsWith('.webp') && (!f.path.contains('/pip/') || f.path.contains('still_'))) {
          if (!ctx.mounted) break;
          await precacheImage(AssetImage(f.path), ctx);
        }
      }
    });
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          builder: (c, child) =>
              JungleDawnIntro(mode: IntroMode.full, playKey: const Key('none'), guardJank: false, child: child!),
          home: shots['home'],
        ),
      ),
    );
    await t.pump(); // the intro clock starts on this frame
    var at = 0;
    // UI_SHOTS_INTRO_STEP=40 renders every 40 ms (enough for a video).
    final step = int.tryParse(Platform.environment['UI_SHOTS_INTRO_STEP'] ?? '');
    final times = step == null
        ? [0, 200, 560, 860, 1150, 1600, 2160, 2400, 2600]
        : [for (var ms = step; ms <= 2620; ms += step) ms];
    for (final ms in times) {
      if (ms > at) await t.pump(Duration(milliseconds: ms - at));
      at = ms;
      await t.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: step == null ? 1 : 2);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory('$_out/intro').createSync(recursive: true);
        File('$_out/intro/${ms.toString().padLeft(4, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    await t.pump(const Duration(seconds: 3));
  });
}

void _nop() {}
