// OWNER: UI agent. Launch intro "Paper Garden" over the live Home screen:
// plain paper frame 0, gold medallion, Pip lifting his head, game name,
// gold loading bar, and Pip moving to his stone on Home.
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
  /// 2,620 ms: first install and first cold start of each day.
  full,

  /// 450 ms: later cold starts the same day (Pip keeps his still picture).
  short,

  /// 150 ms cross-fade when the player asks for less motion.
  fade,
}

extension on IntroMode {
  Duration get length => switch (this) {
    IntroMode.full => const Duration(milliseconds: 2620),
    IntroMode.short => const Duration(milliseconds: 450),
    IntroMode.fade => const Duration(milliseconds: 150),
  };
}

/// Same colour as the system splash, so the first frame never flashes.
const splashPaper = AppColors.paper;
const kIntroLogo = 'assets/images/hero/title.webp';
const _medallion = 'assets/images/hero/medallion.webp';
const _halo = 'assets/images/hero/halo.webp';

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
  });

  final IntroMode mode;
  final Widget child;
  final Key playKey;
  final int particles;

  /// Low tier and Battery Saver show Pip's still picture and skip extra glow/sparkles.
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
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.mode.length);
  late final AppLifecycleListener _life = AppLifecycleListener(onHide: skip);
  bool _done = false;
  bool _guarding = false;
  bool _observing = false;
  bool _hapticFired = false;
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
    _c.addListener(_checkHaptic);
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

  void _checkHaptic() {
    if (_hapticFired || widget.mode != IntroMode.full) return;
    final ms = _c.value * widget.mode.length.inMilliseconds;
    if (ms >= 2330) {
      _hapticFired = true;
      HapticFeedback.lightImpact();
    }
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
    _c.removeListener(_checkHaptic);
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
    for (final path in [
      kIntroLogo,
      _medallion,
      _halo,
      PaperBackground.path(PaperStyle.plain),
      PipView.still(PipPose.rise),
    ]) {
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
              builder: (_, _) => _Scene(
                tl: _Timeline(_c.value * widget.mode.length.inMilliseconds, widget.mode, lowTier: widget.lowTier),
              ),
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

/// The tracks of spec §5 ("Paper Garden", 2,620 ms full mode), each 0..1 for [ms].
class _Timeline {
  const _Timeline(this.ms, this.mode, {this.lowTier = false});
  final IntroMode mode;
  final double ms;
  final bool lowTier;

  bool get full => mode == IntroMode.full;
  bool get short => mode == IntroMode.short;
  bool get fade => mode == IntroMode.fade;

  /// 0..260 ms: starts as plain paper; paper layer over the medal fades out.
  double get paperVeil => full ? 1 - _seg(ms, 0, 260) : 0;

  /// 40..560 ms: medal and Pip scale 0.80 -> 1.00, move up 34 dp, with pop.
  double get medal => full ? Curves.easeOutBack.transform(_seg(ms, 40, 560)) : 1;

  /// 380..860 ms: laurel leaves reveal bottom to top.
  double get laurel => full ? Curves.easeOutCubic.transform(_seg(ms, 380, 860)) : 1;

  /// 520..1240 ms: light runs once round the gold ring.
  double get ringLight => (full && !lowTier) ? _seg(ms, 520, 1240) : 0;

  /// 620..1260 ms (SNAKE) + 960..1512 ms (SLITHER) title reveal.
  double get snakeTitle => full ? Curves.easeOutBack.transform(_seg(ms, 620, 1260)) : 1;
  double get slitherTitle => full ? Curves.easeOutCubic.transform(_seg(ms, 960, 1512)) : 1;

  /// 1000..1300 ms: warm gold glow grows behind medal, settles at 55%.
  double get glow => (full && !lowTier)
      ? (ms < 1300 ? Curves.easeOut.transform(_seg(ms, 1000, 1300)) : 1 - 0.45 * _seg(ms, 1300, 1700))
      : 0;

  /// 1180..1970 ms: 4 gold sparkles, 430 ms each.
  double get sparkle => (full && !lowTier) ? _seg(ms, 1180, 1970) : 0;

  /// 1340..1860 ms: light sweep across the game name.
  double get shine => (full && !lowTier) ? _seg(ms, 1340, 1860) : 0;

  /// 180..420 ms fade in; 380..1950 ms fill (4% -> 62% at 1200 -> 100%).
  double get barOpacity => full ? _seg(ms, 180, 420) * (1 - _seg(ms, 1990, 2200)) : 1;

  double get bar {
    if (short) return Curves.easeInOut.transform(_seg(ms, 0, 300));
    if (fade) return 1;
    if (ms <= 380) return 0.04;
    if (ms <= 1200) return 0.04 + 0.58 * Curves.easeOut.transform(_seg(ms, 380, 1200));
    return 0.62 + 0.38 * Curves.easeInOut.transform(_seg(ms, 1200, 1950));
  }

  int get dots => 1 + (ms ~/ 300) % 3;

  /// 2000..2260 ms: medal grows to 107% & fades; name moves up 14 dp & fades.
  double get leaveMedal => switch (mode) {
    IntroMode.full => Curves.easeInOut.transform(_seg(ms, 2000, 2260)),
    IntroMode.short => Curves.easeInOut.transform(_seg(ms, 300, 450)),
    IntroMode.fade => _seg(ms, 0, 150),
  };

  /// 2000..2480 ms: Pip moves from medal (96.5, 150, 197x217) to Home (59.8, 307, 270x297.5).
  double get pipHome => full ? Curves.easeInOutCubic.transform(_seg(ms, 2000, 2480)) : 0;

  /// 2420..2620 ms: final handoff fade so live Home underneath takes over seamlessly.
  double get sceneOut => switch (mode) {
    IntroMode.full => _seg(ms, 2420, 2620),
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
      opacity: 1 - tl.sceneOut,
      child: PaperBackground(
        child: LayoutBuilder(
          builder: (_, box) {
            final size = box.biggest;
            final k = math.min(size.width / 390, size.height / 844);
            final x0 = (size.width - 390 * k) / 2, y0 = (size.height - 844 * k) / 2;
            Widget at(double x, double y, double w, double h, Widget child) =>
                Positioned(left: x0 + x * k, top: y0 + y * k, width: w * k, height: h * k, child: child);

            final medalScale = tl.full ? (0.80 + 0.20 * tl.medal) * (1 + 0.07 * tl.leaveMedal) : 1.0;
            final medalLift = tl.full ? (1 - tl.medal.clamp(0.0, 1.0)) * 34 : 0.0;
            final medalAlpha = (1 - tl.paperVeil) * (1 - tl.leaveMedal);

            // Pip moves from (96.5, 150, 197x217) to Home (59.8, 307, 270x297.5).
            final pT = tl.pipHome;
            final pipX = ui.lerpDouble(96.5, 59.8, pT)!;
            final pipY = ui.lerpDouble(150 + medalLift, 307, pT)!;
            final pipW = ui.lerpDouble(197, 270, pT)!;
            final pipH = ui.lerpDouble(217, 297.5, pT)!;
            final pipScale = pT > 0 ? 1.0 : (tl.full ? 0.80 + 0.20 * tl.medal : 1.0);

            return Stack(
              children: [
                if (tl.glow > 0)
                  at(
                    25,
                    118 + medalLift,
                    340,
                    320,
                    Opacity(
                      opacity: (tl.glow * (1 - tl.leaveMedal)).clamp(0.0, 1.0),
                      child: Image.asset(_halo, fit: BoxFit.contain, excludeFromSemantics: true),
                    ),
                  ),
                at(
                  45,
                  148 + medalLift,
                  300,
                  259,
                  Opacity(
                    opacity: medalAlpha.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: medalScale,
                      child: ClipRect(
                        clipper: _BottomUpClipper(tl.laurel),
                        child: Image.asset(
                          _medallion,
                          fit: BoxFit.fill,
                          excludeFromSemantics: true,
                          gaplessPlayback: true,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
                if (tl.ringLight > 0 && tl.ringLight < 1)
                  at(
                    45,
                    148 + medalLift,
                    300,
                    259,
                    Opacity(
                      opacity: (math.sin(tl.ringLight * math.pi) * 0.55 * (1 - tl.leaveMedal)).clamp(0.0, 1.0),
                      child: Transform.rotate(
                        angle: tl.ringLight * math.pi * 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(
                              colors: [
                                Colors.transparent,
                                AppColors.gold.withValues(alpha: 0.5),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.15, 0.3],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                at(
                  pipX,
                  pipY,
                  pipW,
                  pipH,
                  Opacity(
                    opacity: (1 - tl.paperVeil).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: pipScale,
                      child: (tl.full && !tl.lowTier)
                          ? PipView(PipPose.rise, width: pipW * k)
                          : Image.asset(
                              PipView.still(PipPose.rise),
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                              gaplessPlayback: true,
                            ),
                    ),
                  ),
                ),
                at(
                  60,
                  436 + 26 * (1 - tl.snakeTitle) - 14 * tl.leaveMedal,
                  270,
                  97,
                  Opacity(
                    opacity: (tl.snakeTitle.clamp(0.0, 1.0) * (1 - tl.leaveMedal)).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: tl.full ? 0.80 + 0.20 * tl.snakeTitle : 1.0,
                      child: Semantics(
                        label: 'Snakes Slither',
                        child: ExcludeSemantics(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                kIntroLogo,
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                                filterQuality: FilterQuality.medium,
                              ),
                              if (tl.shine > 0 && tl.shine < 1)
                                FractionallySizedBox(
                                  widthFactor: 0.32,
                                  alignment: Alignment(-1.4 + 2.8 * tl.shine, 0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withValues(alpha: 0.35),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (tl.sparkle > 0 && tl.sparkle < 1)
                  ..._sparkles(x0, y0, k, tl.sparkle * (1 - tl.leaveMedal)),
                if (!tl.fade && tl.barOpacity > 0) ...[
                  at(
                    103,
                    762,
                    184,
                    15,
                    Opacity(
                      opacity: tl.barOpacity.clamp(0.0, 1.0),
                      child: ExcludeSemantics(
                        child: ProgressBar(value: tl.bar, height: 15 * k, dark: true),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: y0 + 785 * k,
                    child: Opacity(
                      opacity: tl.barOpacity.clamp(0.0, 1.0),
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
                                '.' * tl.dots,
                                style: AppText.serif(13, color: AppColors.bronze, height: 1.38),
                              ),
                            ),
                          ],
                        ),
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

  List<Widget> _sparkles(double x0, double y0, double k, double t) {
    const spots = [
      (78.0, 168.0, 0.0),
      (298.0, 185.0, 0.25),
      (84.0, 358.0, 0.50),
      (302.0, 456.0, 0.72),
    ];
    return [
      for (final (sx, sy, start) in spots)
        if (t > start && t < start + 0.55)
          Positioned(
            left: x0 + sx * k,
            top: y0 + sy * k,
            width: 16 * k,
            height: 16 * k,
            child: Opacity(
              opacity: math.sin(((t - start) / 0.55).clamp(0.0, 1.0) * math.pi),
              child: Transform.rotate(
                angle: t * 2.2,
                child: const Icon(Icons.auto_awesome, color: AppColors.gold, size: 16),
              ),
            ),
          ),
    ];
  }
}

class _BottomUpClipper extends CustomClipper<Rect> {
  _BottomUpClipper(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) {
    final f = fraction.clamp(0.0, 1.0);
    final top = size.height * (1 - f) * 0.35;
    return Rect.fromLTRB(0, top, size.width, size.height);
  }

  @override
  bool shouldReclip(_BottomUpClipper old) => old.fraction != fraction;
}
