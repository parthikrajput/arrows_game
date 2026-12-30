// OWNER: UI agent. Launch intro "Paper Garden" over the live Home screen.
// Full mode: the medal from Android's splash moves into place, Pip lifts his head, the name
// arrives letter by letter, then Pip flies to his stone and the loading bar
// grows into PLAY NOW. The bar follows the animation clock only; nothing ever
// waits for it. Spec: specs/tech/splash-and-instant-launch.md §5.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import 'intro_stage.dart';

enum IntroMode {
  /// 2,620 ms: first install and first cold start of each day.
  full,

  /// 450 ms: when the full intro's pictures are not ready in time (Pip keeps his still picture).
  short,

  /// 150 ms cross-fade when the player asks for less motion.
  fade,
}

extension on IntroMode {
  Duration get length => switch (this) {
    IntroMode.full => const Duration(milliseconds: _fullMs),
    IntroMode.short => const Duration(milliseconds: 450),
    IntroMode.fade => const Duration(milliseconds: 150),
  };
}

const _fullMs = 2620;

/// Same colour as the system splash, so the first frame never flashes.
const splashPaper = AppColors.paper;
const kIntroLogo = 'assets/images/hero/title.webp';
const _medallion = 'assets/images/hero/medallion.webp';
const _dir = 'assets/images/hero/splash';

/// Width of the medal in Android's splash picture (res/drawable-nodpi/splash_medal.webp).
const _splashMedalDp = 210.0;
const _ring = '$_dir/ring.webp', _laurel = '$_dir/laurel.webp', _sheet = '$_dir/rise_sheet.webp';

/// Marks Home's Pip, so the intro's Pip lands exactly on him.
const kIntroPipKey = ValueKey('intro_home_pip');

/// Letters of the name: file, then place and size inside the 270 × 97 title.
const _snake = [
  ('s1', -1.1, 6.2, 46.2, 56.3),
  ('n1', 31.9, -1.1, 90.7, 67.6),
  ('a1', 106.4, 3.5, 68.3, 65.5),
  ('k1', 159.8, 7.0, 72.4, 63.0),
  ('e1', 221.7, 5.7, 49.4, 50.7),
];
const _slither = [
  ('s2', 47.2, 71.7, 21.9, 26.4),
  ('l2', 69.9, 72.2, 23.5, 25.3),
  ('i2', 94.8, 72.2, 15.1, 25.3),
  ('t2', 111.2, 71.4, 24.8, 26.1),
  ('h2', 137.7, 72.2, 29.4, 25.3),
  ('e2', 168.5, 71.7, 23.5, 25.9),
  ('r2', 192.8, 72.2, 30.0, 25.3),
];

/// Pictures of the full mode.
final _fullArt = [
  _ring,
  _laurel,
  _sheet,
  for (final l in [..._snake, ..._slither]) '$_dir/${l.$1}.webp',
];

/// Starts decoding the intro's pictures before the first frame, while the
/// system splash is still up. Waiting until the intro is built missed its
/// 300 ms limit on a fresh start, so the short intro ran instead of the full one.
void warmUpIntroArt() {
  final paths = [
    kIntroLogo,
    _medallion,
    PaperBackground.path(PaperStyle.plain),
    PipView.still(PipPose.rise),
    ..._fullArt,
  ];
  for (final path in paths) {
    final stream = AssetImage(path).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    // Held only until decoded; the image cache keeps the result for the intro.
    listener = ImageStreamListener(
      (_, _) => stream.removeListener(listener),
      onError: (_, _) => stream.removeListener(listener),
    );
    stream.addListener(listener);
  }
}

/// Plays the intro over [child] (the live app). Home is interactive from
/// frame one: a tap on the Play button (found by [playKey]) goes straight
/// through, any other tap or Back skips to the end within 120 ms.
class JungleDawnIntro extends StatefulWidget {
  const JungleDawnIntro({
    super.key,
    required this.mode,
    required this.child,
    required this.playKey,
    this.particles = 28,
    this.lowTier = false,
    this.onJank,
    this.onDone,
    this.guardJank = true,
    this.shown,
    this.alreadyPlayed = false,
    this.screenHeightPx,
  });

  /// Whole screen in pixels, nav bar included: Android's splash centres its
  /// medal on it. Null uses the middle of the app's own area.
  final int? screenHeightPx;

  /// The intro already ran in this session and the app tree was built again
  /// (a cloud restore): show only [child], as after the intro.
  final bool alreadyPlayed;

  final IntroMode mode;

  /// Completes when the app is really on screen. The app starts before
  /// Android shows it, so without this the intro ran unseen behind the system
  /// splash. Null (tests) starts at once.
  final Future<void>? shown;
  final Widget child;
  final Key playKey;
  final int particles;

  /// Low tier or Battery Saver: still Pip, no ring light, glow or sparkles.
  final bool lowTier;

  /// Called with the slow frame's span when the jank guard aborts.
  final void Function(int ms)? onJank;
  final VoidCallback? onDone;

  /// Skip the intro when one of the first frames is slow (off for screenshots).
  final bool guardJank;

  @override
  State<JungleDawnIntro> createState() => _JungleDawnIntroState();
}

class _JungleDawnIntroState extends State<JungleDawnIntro> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late IntroMode _mode = widget.mode;
  late final AnimationController _c = AnimationController(vsync: this, duration: _mode.length);
  late final AppLifecycleListener _life = AppLifecycleListener(onHide: skip);
  final _clock = ValueNotifier<double?>(null);
  Timer? _wait;
  bool _started = false;
  bool _done = false;
  bool _guarding = false;
  bool _observing = false;
  bool _onScreen = false;
  bool _startWanted = false;
  bool _picturesAsked = false;
  int _framesSeen = 0;

  double get _ms => _c.value * _mode.length.inMilliseconds;

  @override
  void initState() {
    super.initState();
    _life;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    // A skip restarts the animation, so completion is watched, not awaited.
    _c.addStatusListener((st) {
      if (st == AnimationStatus.completed) _finish();
    });
    _c.addListener(() => _clock.value = _mode == IntroMode.full && !_done ? _ms : null);
    if (widget.alreadyPlayed) {
      _done = true;
      return;
    }
    if (_mode == IntroMode.full) {
      _clock.value = 0;
    } else {
      _start();
    }
    // Registered after the router's own back handler, so Back reaches the
    // intro first and skips it instead of leaving the app.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_done || !mounted) return;
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    });
    final shown = widget.shown;
    if (shown == null) {
      _shownNow();
    } else {
      // Android's splash fades out for 120 ms after the first frame; the
      // medal waits under it. Never more than 3 s if the signal is lost.
      shown
          .timeout(const Duration(seconds: 3), onTimeout: () {})
          .then((_) => Future<void>.delayed(const Duration(milliseconds: 120)))
          .then((_) {
            if (mounted) _shownNow();
          });
    }
  }

  void _shownNow() {
    if (_onScreen) return;
    _onScreen = true;
    if (widget.guardJank && !_done) {
      SchedulerBinding.instance.addTimingsCallback(_jankGuard);
      _guarding = true;
    }
    if (_startWanted) {
      _start();
    } else if (_picturesAsked) {
      _armPictureWait();
    }
  }

  void _start() {
    if (_started) return;
    if (!_onScreen) {
      _startWanted = true;
      return;
    }
    _started = true;
    _wait?.cancel();
    _c.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Already decoding since main(); this only makes sure they stay cached.
    for (final path in [kIntroLogo, _medallion, PaperBackground.path(PaperStyle.plain), PipView.still(PipPose.rise)]) {
      precacheImage(AssetImage(path), context);
    }
    if (_mode != IntroMode.full || _picturesAsked) return;
    _picturesAsked = true;
    Future.wait([for (final p in _fullArt) precacheImage(AssetImage(p), context)]).then((_) {
      if (mounted) _start();
    });
    if (_onScreen) _armPictureWait();
  }

  /// Once on screen, the medal starts when its pictures are ready, at most
  /// 300 ms late; after that the short intro runs instead.
  void _armPictureWait() {
    if (_started || _startWanted || _wait != null) return;
    _wait = Timer(const Duration(milliseconds: 300), () {
      if (_started || !mounted) return;
      setState(() {
        _mode = IntroMode.short;
        _c.duration = _mode.length;
        _clock.value = null;
      });
      _start();
    });
  }

  @override
  Future<bool> didPopRoute() async {
    if (_done) return false;
    skip();
    return true;
  }

  void _stopGuard() {
    if (_guarding) SchedulerBinding.instance.removeTimingsCallback(_jankGuard);
    _guarding = false;
  }

  void _stopObserving() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    _observing = false;
  }

  /// First 5 frames: one slower than 100 ms aborts into skip mode. Start-up
  /// frames often run just over 50 ms while pictures load, so a tighter limit
  /// skipped the intro on every start, even on fast phones.
  void _jankGuard(List<ui.FrameTiming> timings) {
    for (final t in timings) {
      if (++_framesSeen > 5) {
        _stopGuard();
        return;
      }
      final ms = t.totalSpan.inMilliseconds;
      if (ms > 100) {
        widget.onJank?.call(ms);
        skip();
        return;
      }
    }
  }

  /// Runs the rest of the timeline in 120 ms, so every part ends in place.
  void skip() {
    if (_done) return;
    if (!_started) {
      _started = true;
      _wait?.cancel();
    } else if (!_c.isAnimating) {
      return;
    }
    final left = 1 - _c.value;
    _c.animateTo(1, duration: Duration(milliseconds: (120 * left).ceil().clamp(1, 120)));
  }

  void _finish() {
    if (_done || !mounted) return;
    _stopGuard();
    _stopObserving();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    setState(() => _done = true);
    _clock.value = null;
    widget.onDone?.call();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _stopGuard();
    _stopObserving();
    _life.dispose();
    _c.dispose();
    _clock.dispose();
    super.dispose();
  }

  /// Screen rect of the first widget with [key], if Home shows one.
  Rect? _rectOf(Key key) {
    Rect? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        final box = e.renderObject;
        if (box is RenderBox && box.hasSize && box.attached) found = box.localToGlobal(Offset.zero) & box.size;
        return;
      }
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return found;
  }

  Rect? _playRect() => _rectOf(widget.playKey);

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    children: [
      IntroStage(clock: _clock, child: widget.child),
      // The layers are gone once the intro ends, so idle Home costs 0 frames.
      if (!_done)
        Positioned.fill(
          child: _TapCatcher(
            passThrough: _playRect,
            onTap: skip,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => _mode == IntroMode.full
                  ? _FullScene(
                      ms: _ms,
                      calm: widget.lowTier || PipView.stillOnly,
                      play: _playRect(),
                      pip: _rectOf(kIntroPipKey),
                      screenHeightPx: widget.screenHeightPx,
                    )
                  : _Scene(tl: _Timeline(_ms, _mode)),
            ),
          ),
        ),
    ],
  );
}

/// Absorbs taps (skipping the intro) except inside [passThrough], where the
/// tap reaches the live Play button underneath.
class _TapCatcher extends SingleChildRenderObjectWidget {
  const _TapCatcher({required this.passThrough, required this.onTap, super.child});
  final Rect? Function() passThrough;
  final VoidCallback onTap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapCatcher(passThrough, onTap);

  @override
  void updateRenderObject(BuildContext context, _RenderTapCatcher r) => r
    ..passThrough = passThrough
    ..onTap = onTap;
}

class _RenderTapCatcher extends RenderProxyBox {
  _RenderTapCatcher(this.passThrough, this.onTap);
  Rect? Function() passThrough;
  VoidCallback onTap;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final play = passThrough();
    if (play != null && play.contains(localToGlobal(position))) {
      onTap();
      return false; // the Play button gets this tap
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerDownEvent) onTap();
  }
}

double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Short and fade modes of spec §5, each 0..1 for the time [ms].
class _Timeline {
  const _Timeline(this.ms, this.mode);
  final IntroMode mode;
  final double ms;

  bool get fade => mode == IntroMode.fade;

  double get bar => switch (mode) {
    IntroMode.full => 1,
    IntroMode.short => Curves.easeInOut.transform(_seg(ms, 0, 300)),
    IntroMode.fade => 1,
  };
  int get dots => 1 + (ms ~/ 300) % 3;

  /// Everything fades and the live Home shows through.
  double get leave => switch (mode) {
    IntroMode.full => 1,
    IntroMode.short => Curves.easeInOut.transform(_seg(ms, 300, 450)),
    IntroMode.fade => _seg(ms, 0, 150),
  };
}

/// Places are for a 390 × 844 screen and scale with it.
class _Scene extends StatelessWidget {
  const _Scene({required this.tl});
  final _Timeline tl;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Opacity(
      opacity: 1 - tl.leave,
      child: PaperBackground(
        child: LayoutBuilder(
          builder: (_, box) {
            final size = box.biggest;
            final k = math.min(size.width / 390, size.height / 844);
            final x0 = (size.width - 390 * k) / 2, y0 = (size.height - 844 * k) / 2;
            Widget at(double x, double y, double w, double h, Widget child) =>
                Positioned(left: x0 + x * k, top: y0 + y * k, width: w * k, height: h * k, child: child);
            return Stack(
              children: [
                at(
                  45,
                  148,
                  300,
                  259,
                  Image.asset(
                    _medallion,
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                at(
                  96.5,
                  150,
                  197,
                  217,
                  Image.asset(PipView.still(PipPose.rise), excludeFromSemantics: true, gaplessPlayback: true),
                ),
                at(
                  60,
                  436,
                  270,
                  97,
                  Image.asset(
                    kIntroLogo,
                    fit: BoxFit.fill,
                    semanticLabel: 'Snakes Slither',
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                if (!tl.fade) ...[
                  at(
                    103,
                    762,
                    184,
                    15,
                    ExcludeSemantics(
                      child: ProgressBar(value: tl.bar, height: 15 * k, dark: true),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: y0 + 785 * k,
                    child: ExcludeSemantics(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            AppLocalizations.of(context)?.loadingWord ?? 'LOADING',
                            style: AppText.serif(13, color: AppColors.bronze, height: 1.38),
                          ),
                          SizedBox(
                            width: 14,
                            child: Text('.' * tl.dots, style: AppText.serif(13, color: AppColors.bronze, height: 1.38)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
}

const _io = Cubic(.45, 0, .25, 1);
const _out = Cubic(.2, .8, .3, 1);
const _back = Cubic(.3, 1.5, .5, 1);
const _pop = Cubic(.3, 1.25, .5, 1);

/// The full intro (2,620 ms). Places are for a 390 × 844 screen and scale
/// with it; Pip and the button end on Home's own [pip] and [play].
class _FullScene extends StatelessWidget {
  const _FullScene({required this.ms, required this.calm, required this.play, required this.pip, this.screenHeightPx});
  final double ms;
  final int? screenHeightPx;

  /// Low tier or Battery Saver: still Pip, no ring light, glow or sparkles.
  final bool calm;
  final Rect? play, pip;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (_, box) {
        final size = box.biggest;
        final k = math.min(size.width / 390, size.height / 844);
        final x0 = (size.width - 390 * k) / 2, y0 = (size.height - 844 * k) / 2;
        Rect r(double x, double y, double w, double h) => Rect.fromLTWH(x0 + x * k, y0 + y * k, w * k, h * k);
        Widget at(Rect b, Widget child) => Positioned.fromRect(rect: b, child: child);

        // Medal and Pip start where Android's splash drew them (210 dp wide,
        // centred on the whole screen, nav bar included) and move to their
        // place, so the hand-over from the splash can't be seen.
        final grow = _pop.transform(_seg(ms, 40, 560));
        final home = r(45, 148, 300, 259);
        final px = screenHeightPx ?? 0;
        final screenH = px > 0 ? px / View.of(context).devicePixelRatio : size.height;
        final splashCentre = Offset(size.width / 2, screenH / 2);
        final s0 = _splashMedalDp / home.width;
        Rect group(Rect b) {
          final start = Rect.fromCenter(
            center: splashCentre + (b.center - home.center) * s0,
            width: b.width * s0,
            height: b.height * s0,
          );
          return Rect.lerp(start, b, grow)!;
        }

        final leave = _io.transform(_seg(ms, 2000, 2260));
        final medal = group(home);
        final medalBox = Rect.fromCenter(
          center: medal.center,
          width: medal.width * (1 + .07 * leave),
          height: medal.height * (1 + .07 * leave),
        );
        final medalOn = 1 - leave;

        // Pip leaves the medal for his stone on Home.
        var pipBox = group(r(96.5, 150, 197.1, 216.8));
        var pipOn = 1.0;
        final fly = const Cubic(.5, 0, .2, 1).transform(_seg(ms, 2000, 2480));
        if (pip != null) {
          pipBox = Rect.lerp(pipBox, pip, fly)!;
        } else {
          pipOn *= 1 - leave;
        }
        final frame = calm ? 19 : (ms < 250 ? 0 : math.min(19, ((ms - 250) / (1000 / 19)).floor()));

        final title = r(60, 436, 270, 97);
        final titleOut = _io.transform(_seg(ms, 2000, 2220));

        final barIn = _out.transform(_seg(ms, 180, 420)) * (1 - _seg(ms, 2000, 2120));
        final fill = ms < 1200
            ? .04 + .58 * const Cubic(.35, .3, .4, 1).transform(_seg(ms, 380, 1200))
            : .62 + .38 * const Cubic(.5, .2, .4, 1).transform(_seg(ms, 1200, 1950));
        final bar = r(103, 762, 184, 15);

        final glow = calm
            ? 0.0
            : ms < 1300
            ? _out.transform(_seg(ms, 1000, 1300))
            : ms < 1900
            ? 1 - .45 * _seg(ms, 1300, 1900)
            : .55 * (1 - _seg(ms, 1900, 2150));
        final glowScale = ms < 1300
            ? .8 + .2 * _out.transform(_seg(ms, 1000, 1300))
            : 1 + .03 * _seg(ms, 1300, 1900) + .07 * _seg(ms, 1900, 2150);

        return Stack(
          children: [
            // Plain paper over Home until the medal leaves.
            if (ms < 2060)
              Positioned.fill(
                child: Opacity(
                  opacity: 1 - _seg(ms, 2000, 2060),
                  child: const PaperBackground(child: SizedBox()),
                ),
              ),
            if (glow > 0)
              at(
                Rect.fromCenter(center: medal.center, width: 390 * k * glowScale, height: 390 * k * glowScale),
                Opacity(
                  opacity: glow.clamp(0.0, 1.0),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(0xBFFFD678), Color(0xBFFFD678), Color(0x59FFDE96), Color(0x00FFE6AA)],
                        stops: [0, .55, .74, 1],
                      ),
                    ),
                  ),
                ),
              ),
            if (medalOn > 0)
              at(
                medalBox,
                Opacity(
                  opacity: medalOn,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRect(clipper: _FromBottom(_out.transform(_seg(ms, 380, 860))), child: _picture(_laurel)),
                      _picture(_ring),
                      if (!calm && ms > 520 && ms < 1240) CustomPaint(painter: _RingLight(ms)),
                    ],
                  ),
                ),
              ),
            if (pipOn > 0)
              at(
                pipBox,
                Opacity(
                  opacity: pipOn.clamp(0.0, 1.0),
                  child: calm ? _picture(PipView.still(PipPose.rise)) : _RiseFrame(frame),
                ),
              ),
            if (titleOut < 1)
              at(
                title.shift(Offset(0, -14 * k * titleOut)),
                Opacity(
                  opacity: 1 - titleOut,
                  child: Semantics(
                    label: 'Snakes Slither',
                    child: ExcludeSemantics(
                      child: _Title(ms: ms, k: k),
                    ),
                  ),
                ),
              ),
            if (!calm)
              for (final (i, (x, y, s)) in const [
                (60.0, 186.0, 20.0),
                (304.0, 214.0, 16.0),
                (46.0, 424.0, 15.0),
                (318.0, 446.0, 19.0),
              ].indexed)
                if (ms > 1180 + i * 120 && ms < 1610 + i * 120)
                  at(r(x, y, s, s), CustomPaint(painter: _Sparkle(ms - 1180 - i * 120))),
            if (barIn > 0) ...[
              at(
                bar,
                Opacity(
                  opacity: barIn,
                  child: Transform.scale(
                    scaleX: .6 + .4 * _out.transform(_seg(ms, 180, 420)),
                    child: ExcludeSemantics(
                      child: ProgressBar(value: fill, height: 15 * k, dark: true),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: y0 + 785 * k,
                child: Opacity(
                  opacity: barIn,
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppLocalizations.of(context)?.loadingWord ?? 'LOADING',
                          style: AppText.serif(13, color: AppColors.bronze, height: 1.38),
                        ),
                        SizedBox(
                          width: 14,
                          child: Text(
                            '.' * (1 + (ms ~/ 300) % 3),
                            style: AppText.serif(13, color: AppColors.bronze, height: 1.38),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            // The loading bar grows into Home's PLAY NOW button.
            if (play != null && ms > 1990 && ms < 2420)
              at(
                Rect.lerp(bar, play, _back.transform(_seg(ms, 1990, 2330)))!,
                Opacity(
                  opacity: _seg(ms, 1990, 2030) * (1 - _seg(ms, 2330, 2420)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: kGreenButton,
                      borderRadius: BorderRadius.circular(40),
                      border: Border.all(color: AppColors.gold, width: 3),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  static Widget _picture(String path) => Image.asset(
    path,
    fit: BoxFit.fill,
    excludeFromSemantics: true,
    gaplessPlayback: true,
    filterQuality: FilterQuality.medium,
  );
}

/// Shows the bottom part of its child: [f] 0 = nothing, 1 = all.
class _FromBottom extends CustomClipper<Rect> {
  const _FromBottom(this.f);
  final double f;
  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, size.height * (1 - f), size.width, size.height);
  @override
  bool shouldReclip(_FromBottom o) => o.f != f;
}

/// One frame of Pip lifting his head, from a 5 × 4 sheet.
class _RiseFrame extends StatelessWidget {
  const _RiseFrame(this.frame);
  final int frame;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final w = box.maxWidth, h = box.maxHeight;
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: w * 5,
          maxWidth: w * 5,
          minHeight: h * 4,
          maxHeight: h * 4,
          child: Transform.translate(
            offset: Offset(-(frame % 5) * w, -(frame ~/ 5) * h),
            child: Image.asset(
              _sheet,
              width: w * 5,
              height: h * 4,
              fit: BoxFit.fill,
              excludeFromSemantics: true,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
    },
  );
}

/// The name: SNAKE pops up letter by letter, SLITHER moves in like a snake,
/// then one light passes over it.
class _Title extends StatelessWidget {
  const _Title({required this.ms, required this.k});
  final double ms, k;

  @override
  Widget build(BuildContext context) {
    Widget letter((String, double, double, double, double) l, double opacity, Offset move, double scale) => Positioned(
      left: l.$2 * k,
      top: l.$3 * k,
      width: l.$4 * k,
      height: l.$5 * k,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: move * k,
          child: Transform.scale(scale: scale, child: _FullScene._picture('$_dir/${l.$1}.webp')),
        ),
      ),
    );
    final letters = Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (i, l) in _snake.indexed)
          () {
            final s = 620.0 + i * 75;
            if (ms < s) return const SizedBox();
            final a = _back.transform(_seg(ms, s, s + 120)), b = _back.transform(_seg(ms, s + 120, s + 340));
            final y = ms < s + 120 ? 26 - 18 * a : 8 * (1 - b);
            final sc = ms < s + 120 ? .8 + .14 * a : .94 + .06 * b;
            return letter(l, _seg(ms, s, s + 120), Offset(0, y), sc);
          }(),
        for (final (i, l) in _slither.indexed)
          () {
            final s = 960.0 + i * 42;
            if (ms < s) return const SizedBox();
            // From 9 dp left: up 7, down 4, then rest.
            Offset lerp(Offset a, Offset b, double a0, double a1) =>
                Offset.lerp(a, b, _io.transform(_seg(ms, s + a0, s + a1)))!;
            final at = ms < s + 90
                ? lerp(const Offset(-9, 0), const Offset(-5, -7), 0, 90)
                : ms < s + 190
                ? lerp(const Offset(-5, -7), const Offset(-2, 4), 90, 190)
                : lerp(const Offset(-2, 4), Offset.zero, 190, 300);
            return letter(l, _seg(ms, s, s + 90), at, 1);
          }(),
      ],
    );
    if (ms < 1340 || ms > 1860) return letters;
    // c: centre of the light, as a part of the title width.
    final c = 1.25 - 1.5 * (1.3 - 1.7 * _io.transform(_seg(ms, 1340, 1860)));
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (b) => LinearGradient(
        colors: const [Color(0x00FFFCEC), Color(0xF2FFFCEC), Color(0x00FFFCEC)],
        stops: [c - .2, c, c + .2],
        transform: const GradientRotation(.26),
      ).createShader(b),
      child: letters,
    );
  }
}

/// One light runs once round the gold ring (a 300 × 259 medal box).
class _RingLight extends CustomPainter {
  const _RingLight(this.ms);
  final double ms;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 300;
    final c = Offset(149.85, 129.45) * k;
    // Turn: -70° at 520 ms, -30° at 640, 230° at 1,120, 290° at 1,240.
    final deg = ms < 640
        ? -70 + 40 * _seg(ms, 520, 640)
        : ms < 1120
        ? -30 + 260 * _seg(ms, 640, 1120)
        : 230 + 60 * _seg(ms, 1120, 1240);
    final on = ms < 640 ? _seg(ms, 520, 640) : 1 - _seg(ms, 1120, 1240);
    final turn = (deg - 90) * math.pi / 180;
    final rect = Rect.fromCircle(center: c, radius: 113.2 * k);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30 * k
        ..shader = SweepGradient(
          colors: [
            const Color(0x00FFFAE2),
            Color.fromRGBO(255, 250, 226, .9 * on),
            const Color(0x00FFFAE2),
            const Color(0x00FFFAE2),
          ],
          stops: const [0, .078, .172, 1],
          transform: GradientRotation(turn),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingLight o) => o.ms != ms;
}

/// A four-point gold sparkle, [age] ms old (430 ms in all).
class _Sparkle extends CustomPainter {
  const _Sparkle(this.age);
  final double age;

  @override
  void paint(Canvas canvas, Size size) {
    final up = age < 200;
    final f = up ? _out.transform(age / 200) : _seg(age, 200, 430);
    final scale = up ? .2 + .8 * f : 1 - .7 * f, on = up ? f : 1 - f;
    final s = size.width / 2;
    canvas
      ..translate(s, s)
      ..rotate((up ? 45 * f : 45 + 45 * f) * math.pi / 180)
      ..scale(scale * s / 12);
    final star = Path()
      ..moveTo(0, -12)
      ..quadraticBezierTo(.9, -.9, 12, 0)
      ..quadraticBezierTo(.9, .9, 0, 12)
      ..quadraticBezierTo(-.9, .9, -12, 0)
      ..quadraticBezierTo(-.9, -.9, 0, -12)
      ..close();
    canvas.drawCircle(Offset.zero, 6, Paint()..color = Color.fromRGBO(230, 169, 60, .28 * on));
    canvas.drawPath(star, Paint()..color = Color.fromRGBO(255, 233, 174, on));
  }

  @override
  bool shouldRepaint(_Sparkle o) => o.age != age;
}
