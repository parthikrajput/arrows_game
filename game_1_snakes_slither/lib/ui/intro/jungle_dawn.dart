// OWNER: UI agent. Launch intro "Paper Garden" over the live Home screen:
// paper, gold medallion, Pip lifting his head, the game name and a gold bar.
// The bar follows the animation clock only; nothing ever waits for it.
// Spec: specs/tech/splash-and-instant-launch.md §5.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';

enum IntroMode {
  /// 1,200 ms: first install and first cold start of each day.
  full,

  /// 450 ms: later cold starts the same day (Pip keeps his still picture).
  short,

  /// 150 ms cross-fade when the player asks for less motion.
  fade,
}

extension on IntroMode {
  Duration get length => switch (this) {
    IntroMode.full => const Duration(milliseconds: 1200),
    IntroMode.short => const Duration(milliseconds: 450),
    IntroMode.fade => const Duration(milliseconds: 150),
  };
}

/// Same colour as the system splash, so the first frame never flashes.
const splashPaper = AppColors.paper;
const kIntroLogo = 'assets/images/hero/title.webp';
const _medallion = 'assets/images/hero/medallion.webp';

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
    this.onJank,
    this.onDone,
    this.guardJank = true,
  });

  final IntroMode mode;
  final Widget child;
  final Key playKey;
  final int particles;

  /// Called with the slow frame's span when the jank guard aborts.
  final void Function(int ms)? onJank;
  final VoidCallback? onDone;

  /// Skip the intro when one of the first frames is slow (off for screenshots).
  final bool guardJank;

  @override
  State<JungleDawnIntro> createState() => _JungleDawnIntroState();
}

class _JungleDawnIntroState extends State<JungleDawnIntro> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.mode.length);
  late final AppLifecycleListener _life = AppLifecycleListener(onHide: skip);
  bool _done = false;
  bool _guarding = false;
  bool _observing = false;
  int _framesSeen = 0;

  @override
  void initState() {
    super.initState();
    _life;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    // A skip restarts the animation, so completion is watched, not awaited.
    _c.addStatusListener((st) {
      if (st == AnimationStatus.completed) _finish();
    });
    _c.forward();
    if (widget.guardJank) {
      SchedulerBinding.instance.addTimingsCallback(_jankGuard);
      _guarding = true;
    }
    // Registered after the router's own back handler, so Back reaches the
    // intro first and skips it instead of leaving the app.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_done || !mounted) return;
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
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

  /// First 5 frames: one slower than 50 ms aborts into skip mode.
  void _jankGuard(List<ui.FrameTiming> timings) {
    for (final t in timings) {
      if (++_framesSeen > 5) {
        _stopGuard();
        return;
      }
      final ms = t.totalSpan.inMilliseconds;
      if (ms > 50) {
        widget.onJank?.call(ms);
        skip();
        return;
      }
    }
  }

  /// Runs the rest of the timeline in 120 ms.
  void skip() {
    if (_done || !_c.isAnimating) return;
    final left = 1 - _c.value;
    _c.animateTo(1, duration: Duration(milliseconds: (120 * left).ceil().clamp(1, 120)));
  }

  void _finish() {
    if (_done || !mounted) return;
    _stopGuard();
    _stopObserving();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    setState(() => _done = true);
    widget.onDone?.call();
  }

  @override
  void dispose() {
    _stopGuard();
    _stopObserving();
    _life.dispose();
    _c.dispose();
    super.dispose();
  }

  /// Screen rect of the Play button, if Home shows one.
  Rect? _playRect() {
    Rect? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == widget.playKey) {
        final box = e.renderObject;
        if (box is RenderBox && box.hasSize) found = box.localToGlobal(Offset.zero) & box.size;
        return;
      }
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return found;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Started early; frame 0 itself never waits for a picture.
    for (final path in [kIntroLogo, _medallion, PaperBackground.path(PaperStyle.plain), PipView.still(PipPose.rise)]) {
      precacheImage(AssetImage(path), context);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    children: [
      widget.child,
      // The layers are gone once the intro ends, so idle Home costs 0 frames.
      if (!_done)
        Positioned.fill(
          child: _TapCatcher(
            passThrough: _playRect,
            onTap: skip,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => _Scene(tl: _Timeline(_c.value * widget.mode.length.inMilliseconds, widget.mode)),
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

/// The tracks of spec §5, each 0..1 for the time [ms].
class _Timeline {
  const _Timeline(this.ms, this.mode);
  final IntroMode mode;
  final double ms;

  bool get full => mode == IntroMode.full;
  bool get fade => mode == IntroMode.fade;

  double get medal => full ? Curves.easeOutCubic.transform(_seg(ms, 0, 250)) : 1;

  /// The picture covers the flat mark, so nothing waits for decoding.
  double get picture => full ? _seg(ms, 0, 120) : 1;
  double get title => full ? Curves.easeOut.transform(_seg(ms, 150, 500)) : 1;

  double get bar => switch (mode) {
    IntroMode.full => Curves.easeInOut.transform(_seg(ms, 100, 1000)),
    IntroMode.short => Curves.easeInOut.transform(_seg(ms, 0, 300)),
    IntroMode.fade => 1,
  };
  int get dots => 1 + (ms ~/ 300) % 3;

  /// Everything fades and the live Home shows through.
  double get leave => switch (mode) {
    IntroMode.full => Curves.easeInOut.transform(_seg(ms, 1000, 1200)),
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
            // The system splash shows its mark in the screen centre, so the
            // medallion starts there and moves up to its place.
            final lift = (1 - tl.medal) * (422 - 277.5);
            return Stack(
              children: [
                at(
                  51.5,
                  134 + lift,
                  288,
                  288,
                  Transform.scale(
                    scale: 1.389 * (.72 + .28 * tl.medal),
                    child: const CustomPaint(painter: _FlatMark()),
                  ),
                ),
                at(
                  45,
                  148 + lift,
                  300,
                  259,
                  Transform.scale(
                    scale: .72 + .28 * tl.medal,
                    child: Image.asset(
                      _medallion,
                      opacity: AlwaysStoppedAnimation(tl.picture),
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
                at(
                  96.5,
                  150 + lift,
                  197,
                  217,
                  Transform.scale(
                    scale: .72 + .28 * tl.medal,
                    child: tl.full
                        ? Opacity(
                            opacity: tl.picture,
                            child: PipView(PipPose.rise, width: 197 * k),
                          )
                        : Image.asset(PipView.still(PipPose.rise), excludeFromSemantics: true, gaplessPlayback: true),
                  ),
                ),
                at(
                  60,
                  436 + 8 * (1 - tl.title),
                  270,
                  97,
                  Opacity(
                    opacity: tl.title,
                    child: Image.asset(
                      kIntroLogo,
                      fit: BoxFit.fill,
                      semanticLabel: 'Snakes Slither',
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                    ),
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

/// The system splash mark (android .../drawable/splash_mark.xml) in the same
/// shapes, so frame 0 matches it and never waits for a picture.
class _FlatMark extends CustomPainter {
  const _FlatMark();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 288);
    void oval(double x, double y, double rx, double ry, Color c) =>
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), Paint()..color = c);
    const gold = AppColors.gold, green = AppColors.emeraldTop, deep = AppColors.emerald;
    oval(144, 144, 92.5, 92.5, gold);
    oval(144, 144, 69, 69, AppColors.sageLightTop);
    oval(144, 180, 50, 19, deep);
    oval(144, 175, 50, 19, green);
    oval(146, 166, 36, 14, deep);
    oval(146, 161, 36, 14, green);
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final neck = Path()
      ..moveTo(152, 166)
      ..cubicTo(178, 156, 176, 138, 156, 131)
      ..cubicTo(146, 127, 141, 122, 141, 114);
    canvas.drawPath(neck, line(deep, 20));
    canvas.drawPath(neck, line(green, 16));
    final belly = Path()
      ..moveTo(162, 156)
      ..cubicTo(170, 147, 164, 139, 152, 135)
      ..cubicTo(143, 131, 137, 126, 136, 119);
    canvas.drawPath(belly, line(AppColors.cardTop, 5));
    oval(137, 108, 20, 13, green);
    oval(131, 105, 4.6, 4.6, const Color(0xFFD99A1C));
    oval(130.4, 105, 2, 3.4, deep);
  }

  @override
  bool shouldRepaint(_FlatMark o) => false;
}
