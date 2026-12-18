// OWNER: UI agent. "Jungle Dawn" launch intro (canvas: Main.dc.html splash):
// Cinematic dawn transition: dark canopy parts, sacred golden sunbeams wash in,
// glowing embers and volumetric god rays reveal the live Home screen.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import '../l10n.dart';

enum IntroMode {
  /// 1,200 ms: first install and first cold start of each day.
  full,

  /// 450 ms: later cold starts the same day (no rays, burst or letters).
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

const splashCanopy = Color(0xFF0A2215);
const kIntroLogo = 'assets/images/logo.webp';

// Premium Theme Colors
const _kGoldHighlight = Color(0xFFFFE082);
const _kRoyalGold = Color(0xFFD6A83F);
const _kEmeraldBright = Color(0xFF38B46C);
const _kEmerald = Color(0xFF247A45);
const _kEmeraldDeep = Color(0xFF0F3520);
const _kJungleObsidian = Color(0xFF05160D);
const _kIvory = Color(0xFFF4EEDC);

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

class _JungleDawnIntroState extends State<JungleDawnIntro>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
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
    // Decode the logo before the first intro frame needs it.
    precacheImage(const AssetImage(kIntroLogo), context);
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
              builder: (_, _) {
                final ms = _c.value * widget.mode.length.inMilliseconds;
                final tl = _Timeline(ms, widget.mode);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _BackPainter(tl, widget.particles)),
                    if (tl.logoOpacity > 0) _Logo(tl: tl),
                    CustomPaint(painter: _FrontPainter(tl, widget.particles)),
                  ],
                );
              },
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
double _ease(double t) => Curves.easeInOutCubic.transform(t);

/// Timeline track calculations.
class _Timeline {
  _Timeline(double ms, this.mode)
      : t = ms * (mode == IntroMode.short ? 1200 / 450 : 1),
        ms = ms;

  final IntroMode mode;
  final double ms;
  final double t;

  bool get full => mode == IntroMode.full;
  bool get fade => mode == IntroMode.fade;

  /// Canopy dark → Home.
  double get dawn => fade ? (ms / 150).clamp(0.0, 1.0) : _ease(_seg(t, 480, 1100));
  double get canopyFront => _ease(_seg(t, 380, 950));
  double get canopyBack => _ease(_seg(t, 440, 1010));
  double get rays => full ? _seg(t, 240, 1050) : 0;
  double get sparkles => full ? _seg(t, 220, 850) : 0;
  double get leafBurst => full ? _seg(t, 600, 960) : 0;

  /// Logo lands (scale .72 → 1 with a small overshoot), shines, then lifts away.
  double get logoIn => Curves.easeOutBack.transform(_seg(t, 0, 420));
  double get logoOut => Curves.easeInCubic.transform(_seg(t, 680, 940));
  double get logoOpacity => fade ? 0 : (_seg(t, 0, 160) * (1 - logoOut)).clamp(0.0, 1.0);
  double get logoScale => (.72 + .28 * logoIn) * (1 + .14 * logoOut);
  double get shine => _seg(t, 180, 680);
  double get flare => math.sin(_seg(t, 260, 620) * math.pi);
  double get tagline => _seg(t, 320, 580) * (1 - logoOut);
  double get progress => (ms / (mode == IntroMode.full ? 1200 : (mode == IntroMode.short ? 450 : 150))).clamp(0.0, 1.0);

  /// Gentle 0..1 loop for halos and fireflies.
  double get pulse => .5 + .5 * math.sin(ms / 1200 * math.pi * 2 * 1.5);
}

Offset _logoCenter(Size s) => Offset(s.width / 2, s.height * .38);
double _logoWidth(Size s) => math.min(320, s.width * .72);

// =============================================================================
// LOGO & TAGLINE PRESENTATION
// =============================================================================

class _Logo extends StatelessWidget {
  const _Logo({required this.tl});
  final _Timeline tl;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final size = box.biggest;
      final w = _logoWidth(size);
      final c = _logoCenter(size);
      final h = w * 1.133; // logo aspect (900 × 1020)
      final band = -0.4 + 1.8 * tl.shine;

      return Stack(
        children: [
          // 1. Logo Asset with Dual-Layer Specular Golden Shimmer
          Positioned(
            left: c.dx - w / 2,
            top: c.dy - h / 2 - 50 * tl.logoOut,
            width: w,
            height: h,
            child: Opacity(
              opacity: tl.logoOpacity,
              child: Transform.scale(
                scale: tl.logoScale,
                child: ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (r) => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: const [
                      Color(0x00FFFFFF),
                      Color(0x55FFE8A0),
                      Color(0xEEFFFDF0),
                      Color(0x55FFE8A0),
                      Color(0x00FFFFFF),
                    ],
                    stops: [
                      (band - .18).clamp(0.0, 1.0),
                      (band - .08).clamp(0.0, 1.0),
                      band.clamp(0.0, 1.0),
                      (band + .08).clamp(0.0, 1.0),
                      (band + .18).clamp(0.0, 1.0),
                    ],
                  ).createShader(r),
                  child: Image.asset(
                    kIntroLogo,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    semanticLabel: 'Snake Slither',
                  ),
                ),
              ),
            ),
          ),

          // 2. Anamorphic Horizontal Lens Flare Flash
          if (tl.flare > 0)
            Positioned(
              left: c.dx - w * 0.9,
              top: c.dy - 12 - 50 * tl.logoOut,
              width: w * 1.8,
              height: 24,
              child: IgnorePointer(
                child: Opacity(
                  opacity: (tl.flare * 0.85).clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 0.8,
                        colors: [
                          Colors.white,
                          _kGoldHighlight.withValues(alpha: 0.8),
                          _kRoyalGold.withValues(alpha: 0.3),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.2, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 3. Cinematic Tagline & Subtitle with Gold Laurels
          if (tl.tagline > 0)
            Positioned(
              left: 20,
              right: 20,
              top: c.dy + h / 2 + 8 + 12 * (1 - tl.tagline),
              child: Opacity(
                opacity: tl.tagline,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star, color: _kGoldHighlight, size: 13),
                        const SizedBox(width: 8),
                        Text(
                          context.l10n.introTagline,
                          textAlign: TextAlign.center,
                          style: AppText.fredoka(
                            15,
                            color: _kIvory,
                          ).copyWith(
                            letterSpacing: 1.0,
                            shadows: const [
                              Shadow(color: Color(0xCC000000), offset: Offset(0, 2), blurRadius: 6),
                              Shadow(color: Color(0x66D6A83F), offset: Offset(0, 1), blurRadius: 3),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.star, color: _kGoldHighlight, size: 13),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.introSub,
                      textAlign: TextAlign.center,
                      style: AppText.nunito(
                        12,
                        color: const Color(0xFFB5D8C3),
                        spacing: 0.4,
                      ).copyWith(
                        shadows: const [
                          Shadow(color: Color(0x99000000), offset: Offset(0, 1.5), blurRadius: 4),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 4. Modern Golden Loading Progress Capsule at Bottom
          if (tl.logoOpacity > 0 && tl.full)
            Positioned(
              left: 0,
              right: 0,
              bottom: 42,
              child: Opacity(
                opacity: tl.logoOpacity,
                child: Center(
                  child: SizedBox(
                    width: 170,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            height: 5,
                            color: const Color(0x40000000),
                            child: Stack(
                              children: [
                                FractionallySizedBox(
                                  widthFactor: tl.progress,
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [_kEmeraldBright, _kGoldHighlight, _kRoyalGold],
                                      ),
                                      boxShadow: [
                                        BoxShadow(color: Color(0x66D6A83F), blurRadius: 4),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.introEdition,
                          style: AppText.nunito(
                            9,
                            color: const Color(0x99B5D8C3),
                            spacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

// =============================================================================
// BACK PAINTER: Night-to-Dawn Canopy, Volumetric Rays, Sacred Halo & Fireflies
// =============================================================================

class _BackPainter extends CustomPainter {
  _BackPainter(this.tl, this.particles);
  final _Timeline tl;
  final int particles;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = 1 - tl.dawn;
    if (dark <= 0) return;
    final rect = Offset.zero & size;
    if (tl.fade) {
      canvas.drawRect(rect, Paint()..color = splashCanopy.withValues(alpha: dark));
      return;
    }

    // 1. Deep Obsidian Jungle Night Base
    canvas.saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, dark));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 1.2,
          colors: const [
            Color(0xFF1E5235),
            Color(0xFF103A24),
            _kEmeraldDeep,
            _kJungleObsidian,
          ],
          stops: const [0.0, 0.35, 0.72, 1.0],
        ).createShader(rect),
    );

    // 2. Sacred Golden Aura & Concentric Rings behind Logo
    final c = _logoCenter(size);
    final hr = _logoWidth(size) * (.78 + .08 * tl.pulse);

    // Multi-stop Radiant Gold Halo
    canvas.drawCircle(
      c,
      hr,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _kGoldHighlight.withValues(alpha: .48 * tl.logoOpacity),
            _kRoyalGold.withValues(alpha: .22 * tl.logoOpacity),
            _kEmerald.withValues(alpha: .08 * tl.logoOpacity),
            Colors.transparent,
          ],
          stops: const [0.0, 0.42, 0.75, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: hr)),
    );

    // Concentric Ornate Sacred Geometry Rings
    if (tl.full && tl.logoOpacity > 0) {
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _kGoldHighlight.withValues(alpha: 0.28 * tl.logoOpacity);

      final r1 = _logoWidth(size) * 0.58;
      canvas.drawCircle(c, r1, ringPaint);

      // Cardinal Diamond Marker Pips
      final pipPaint = Paint()..color = _kGoldHighlight.withValues(alpha: 0.45 * tl.logoOpacity);
      for (var a = 0; a < 4; a++) {
        final ang = a * (math.pi / 2);
        final pipOffset = c + Offset(math.cos(ang), math.sin(ang)) * r1;
        canvas.drawCircle(pipOffset, 2.5, pipPaint);
      }
    }

    // 3. Volumetric Sunbeams / God Rays
    _rays(canvas, size);

    // 4. Background Foliage (Parallax layer 1)
    _foliage(canvas, size, tl.canopyBack, back: true);

    // 5. Ambient Luminous Fireflies & Spores
    _fireflies(canvas, size);

    // 6. Foreground Foliage (Parallax layer 2)
    _foliage(canvas, size, tl.canopyFront, back: false);

    canvas.restore();
  }

  /// Volumetric god rays streaming from the canopy
  void _rays(Canvas canvas, Size size) {
    final r = tl.rays;
    if (r <= 0 || r >= 1) return;
    final a = math.sin(r * math.pi) * 0.42;
    final origin = Offset(size.width * 0.82, -size.height * 0.08);

    for (var i = 0; i < 5; i++) {
      final ang = math.pi / 2 + 0.22 + i * 0.15 + (-0.08 + 0.15 * r);
      final len = size.height * 1.35;
      final dir = Offset(math.cos(ang), math.sin(ang));
      final perp = Offset(-dir.dy, dir.dx);
      final w = 30.0 + i * 16;
      final end = origin + dir * len;

      final path = Path()
        ..moveTo(origin.dx + perp.dx * 4, origin.dy + perp.dy * 4)
        ..lineTo(origin.dx - perp.dx * 4, origin.dy - perp.dy * 4)
        ..lineTo(end.dx - perp.dx * w * 2.2, end.dy - perp.dy * w * 2.2)
        ..lineTo(end.dx + perp.dx * w * 2.2, end.dy + perp.dy * w * 2.2)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(origin, end, [
            const Color(0xFFFFF6D0).withValues(alpha: a * (i.isEven ? 1.0 : 0.72)),
            const Color(0x3348C77F).withValues(alpha: a * 0.4),
            Colors.transparent,
          ], [0.0, 0.45, 1.0]),
      );
    }
  }

  /// Luminous fireflies and magical spore motes
  void _fireflies(Canvas canvas, Size size) {
    if (!tl.full) return;
    final rnd = math.Random(7);
    final n = (particles * 0.85).round().clamp(10, 36);
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    final core = Paint();

    for (var i = 0; i < n; i++) {
      final bx = rnd.nextDouble() * size.width;
      final by = size.height * (0.06 + rnd.nextDouble() * 0.88);
      final ph = rnd.nextDouble() * math.pi * 2;
      final drift = tl.ms / 1200;
      final p = Offset(
        bx + math.sin(ph + drift * 5) * 16,
        by - drift * (28 + rnd.nextDouble() * 32),
      );
      final tw = .45 + .55 * (.5 + .5 * math.sin(ph * 3 + tl.ms / 80));
      final a = (tw * _seg(tl.ms, 0, 240)).clamp(0.0, 1.0);

      final isGold = i % 3 != 0;
      final color = isGold ? _kGoldHighlight : _kEmeraldBright;

      // Glow halo
      canvas.drawCircle(p, 8.5, glow..color = color.withValues(alpha: 0.52 * a));

      // Core bright speck
      canvas.drawCircle(p, 2.2, core..color = Colors.white.withValues(alpha: a * 0.95));
    }
  }

  @override
  bool shouldRepaint(_BackPainter o) => o.tl.ms != tl.ms;
}

// =============================================================================
// FRONT PAINTER: Radial Sparkle Burst, Leaf Swirl, and Dawn Light Wipe
// =============================================================================

class _FrontPainter extends CustomPainter {
  _FrontPainter(this.tl, this.particles);
  final _Timeline tl;
  final int particles;

  @override
  void paint(Canvas canvas, Size size) {
    if (tl.full) {
      _sparkles(canvas, size);
      _leafBurst(canvas, size);
    }
  }

  /// Rotating golden diamond sparkle stars
  void _sparkles(Canvas canvas, Size size) {
    final s = tl.sparkles;
    if (s <= 0 || s >= 1) return;
    final c = _logoCenter(size);
    final rnd = math.Random(4);
    final n = (particles * 0.65).round().clamp(10, 26);
    final r0 = _logoWidth(size) * 0.44;

    for (var i = 0; i < n; i++) {
      final ang = (i / n) * math.pi * 2 + rnd.nextDouble() * 0.4;
      final dist = r0 + (45 + rnd.nextDouble() * 95) * Curves.easeOutCubic.transform(s);
      final p = c + Offset(math.cos(ang), math.sin(ang) * 0.92) * dist;
      final a = (math.sin(s * math.pi) * (0.65 + 0.35 * rnd.nextDouble())).clamp(0.0, 1.0);
      final k = 4.5 + rnd.nextDouble() * 6.5;

      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(s * 2.2 + i);

      // Star halo
      canvas.drawCircle(
        Offset.zero,
        k * 1.4,
        Paint()
          ..color = _kGoldHighlight.withValues(alpha: 0.40 * a)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      // 4-pointed diamond star
      final star = Path()
        ..moveTo(0, -k)
        ..quadraticBezierTo(k * 0.12, -k * 0.12, k, 0)
        ..quadraticBezierTo(k * 0.12, k * 0.12, 0, k)
        ..quadraticBezierTo(-k * 0.12, k * 0.12, -k, 0)
        ..quadraticBezierTo(-k * 0.12, -k * 0.12, 0, -k)
        ..close();

      canvas.drawPath(star, Paint()..color = const Color(0xFFFFFBE0).withValues(alpha: a));
      canvas.restore();
    }
  }

  /// Swirling golden and emerald leaves bursting outwards as canopy parts
  void _leafBurst(Canvas canvas, Size size) {
    final burst = tl.leafBurst;
    if (burst <= 0 || burst >= 1) return;
    final origin = Offset(size.width / 2, size.height * 0.68);
    final rnd = math.Random(13);

    for (var i = 0; i < particles; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final d = (60 + rnd.nextDouble() * 105) * Curves.easeOutCubic.transform(burst);
      final p = origin + Offset(math.cos(a), math.sin(a)) * d;
      final gold = i % 3 == 0;
      final alpha = (1.0 - burst).clamp(0.0, 1.0);

      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + burst * 4.5);

      final leafPaint = Paint()
        ..color = (gold ? _kGoldHighlight : _kEmeraldBright).withValues(alpha: alpha);
      canvas.drawPath(_leafPath(12), leafPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FrontPainter o) => o.tl.ms != tl.ms;
}

/// A curved tropical leaf shape pointing along +x, [len] long.
Path _leafPath(double len) => Path()
  ..moveTo(-len / 2, 0)
  ..cubicTo(-len / 4, -len * .32, len / 4, -len * .32, len / 2, 0)
  ..cubicTo(len / 4, len * .32, -len / 4, len * .32, -len / 2, 0)
  ..close();

/// Clusters of rich jungle leaves on both edges that slide apart as [open]
/// goes 0 → 1. Back leaves are lighter and move slower (parallax).
void _foliage(Canvas canvas, Size size, double open, {required bool back}) {
  if (open >= 1) return;
  final rnd = math.Random(back ? 23 : 47);
  final count = back ? 10 : 12;
  final reach = size.width * (back ? 0.75 : 1.22);
  final colors = back
      ? const [Color(0xFF2A6B41), Color(0xFF164426)]
      : const [_kEmerald, Color(0xFF0C2B19)];

  for (final left in [true, false]) {
    final side = left ? -1.0 : 1.0;
    canvas.save();
    canvas.translate(side * open * reach, 0);

    for (var i = 0; i < count; i++) {
      final y = size.height * (i + rnd.nextDouble() * 0.6) / count;
      final len = (back ? 135.0 : 155.0) + rnd.nextDouble() * (back ? 90.0 : 75.0);
      final inset = size.width * (back ? 0.32 : 0.28) - len * 0.85;
      final x = left ? inset : size.width - inset;
      final ang = (left ? 0.0 : math.pi) + (rnd.nextDouble() - 0.5) * 1.25;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(ang);
      canvas.translate(len * 0.35, 0);

      final leaf = _leafPath(len);
      final r = Rect.fromCenter(center: Offset.zero, width: len, height: len * 0.64);

      // Deep realistic drop shadow
      canvas.drawPath(
        leaf.shift(const Offset(4, 9)),
        Paint()
          ..color = const Color(0x73020C06)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );

      // Tropical Emerald Leaf Body
      canvas.drawPath(
        leaf,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ).createShader(r),
      );

      // Golden Specular Rim Highlight (Dawn light catching leaf edge)
      canvas.drawPath(
        leaf,
        Paint()
          ..color = _kGoldHighlight.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      // Midrib vein
      canvas.drawLine(
        Offset(-len / 2 + 6, 0),
        Offset(len / 2 - 8, 0),
        Paint()
          ..color = _kGoldHighlight.withValues(alpha: 0.45)
          ..strokeWidth = 1.8,
      );

      canvas.restore();
    }
    canvas.restore();
  }
}
