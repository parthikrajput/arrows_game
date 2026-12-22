// OWNER: UI agent. Lucky Spin: the daily prize wheel (spec ui-ux-screens §4.21).
// The prize is decided before the wheel turns; the turn only shows it.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/app_keys.dart';
import '../../contracts/ui_feedback.dart';
import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../l10n.dart';

class WheelScreen extends StatefulWidget {
  const WheelScreen({
    super.key,
    required this.data,
    required this.onSpinFree,
    required this.onSpinAd,
    required this.onBack,
  });

  final WheelData data;
  final VoidCallback onSpinFree;
  final VoidCallback onSpinAd;
  final VoidCallback onBack;

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500));
  double _from = 0;
  double _to = 0;
  bool _showOdds = false;
  bool _revealed = true;
  int _lastTick = 0;

  @override
  void initState() {
    super.initState();
    final i = widget.data.prizeIndex;
    if (i != null) _from = _to = _restAngle(i);
    _spin.addListener(_tick);
    _spin.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() => _revealed = true);
    });
  }

  /// Wheel turned so segment [i] sits under the pointer at the top.
  double _restAngle(int i) => -i * 2 * math.pi / widget.data.segments.length;

  @override
  void didUpdateWidget(WheelScreen old) {
    super.didUpdateWidget(old);
    final i = widget.data.prizeIndex;
    if (widget.data.spinSeq != old.data.spinSeq && i != null) {
      _from = _angle;
      final rest = _restAngle(i);
      final base = _from - (_from % (2 * math.pi));
      _to = base + 4 * 2 * math.pi + (rest % (2 * math.pi));
      _revealed = false;
      if (AppMotion.reduced(context)) {
        _spin.value = 1;
        _revealed = true;
      } else {
        _spin.forward(from: 0);
      }
    }
  }

  double get _angle => _from + (_to - _from) * Curves.decelerate.transform(_spin.value);

  void _tick() {
    final seg = (_angle / (2 * math.pi / 8)).floor();
    if (seg != _lastTick) {
      _lastTick = seg;
      UiFeedback.of(context).sound(UiSound.spinTick);
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final prize = d.prizeIndex == null || !_revealed ? null : d.segments[d.prizeIndex!];
    return Scaffold(
      key: AppKeys.wheelScreen,
      backgroundColor: AppColors.paper,
      body: PaperBackground(
        child: SafeArea(
          child: CenteredColumn(
            child: Stack(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
                      child: Row(
                        children: [
                          RoundButton(
                            label: context.l10n.back,
                            onTap: widget.onBack,
                            child: const LineIconView(LineIcon.back, size: 20),
                          ),
                          const Spacer(),
                          RoundButton(
                            label: context.l10n.showPrizeOdds,
                            onTap: () => setState(() => _showOdds = true),
                            child: Text('i', style: AppText.serif(23, color: AppColors.iconGold, height: 1)),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: GoldHeading(context.l10n.luckyLilyWheel, size: 42),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, box) {
                          final size = math.min(380.0, math.min(box.maxWidth - 24, box.maxHeight / 1.05));
                          Widget part(String name, double y) => Positioned(
                            left: 0,
                            top: size * y,
                            width: size,
                            height: size,
                            child: Image.asset(
                              'assets/images/hero/$name.webp',
                              fit: BoxFit.fill,
                              excludeFromSemantics: true,
                              gaplessPlayback: true,
                              filterQuality: FilterQuality.medium,
                            ),
                          );
                          return Center(
                            child: SizedBox(
                              width: size,
                              height: size * 1.045,
                              child: Stack(
                                children: [
                                  part('wheel_foot', .045),
                                  Positioned(
                                    left: size * .1928,
                                    top: size * .1711,
                                    width: size * .6142,
                                    height: size * .6142,
                                    child: AnimatedBuilder(
                                      animation: _spin,
                                      builder: (_, child) => Transform.rotate(angle: _angle, child: child),
                                      child: _Disc(
                                        segments: d.segments,
                                        size: size * .6142,
                                        lit: prize == null ? null : d.prizeIndex,
                                      ),
                                    ),
                                  ),
                                  part('wheel_rim', 0),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: PlainPill(
                        height: 38,
                        fontSize: 16,
                        text: d.timeLocked
                            ? context.l10n.clockOff
                            : prize != null
                            ? context.l10n.youWon(prize.label)
                            : d.freeUsed
                            ? context.l10n.freeSpinUsed
                            : context.l10n.wheelRule,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(48, 14, 48, 20),
                      child: Column(
                        children: [
                          GameButton(
                            key: AppKeys.wheelSpinFree,
                            label: d.freeUsed ? context.l10n.freeSpinUsed : context.l10n.spinFree,
                            height: 64,
                            fontSize: d.freeUsed ? 19 : 26,
                            onTap: d.freeAvailable && !d.busy && _revealed ? widget.onSpinFree : null,
                          ),
                          const SizedBox(height: 12),
                          Semantics(
                            label: context.l10n.watchAdSpinSemantic,
                            child: GameButton(
                              key: AppKeys.wheelSpinAd,
                              tone: ButtonTone.gold,
                              height: 54,
                              fontSize: 18,
                              leading: d.adUsed
                                  ? null
                                  : const LineIconView(LineIcon.video, size: 24, color: AppColors.brownOnGold),
                              label: d.adUsed ? context.l10n.comeBackTomorrow : context.l10n.watchAdSpinAgain,
                              onTap: d.adAvailable && !d.busy && _revealed ? widget.onSpinAd : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_showOdds) _OddsSheet(segments: d.segments, onClose: () => setState(() => _showOdds = false)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The turning part: eight prizes on cream, amber and green. Names and icons
/// are drawn here, so they follow the language.
class _Disc extends StatelessWidget {
  const _Disc({required this.segments, required this.size, required this.lit});
  final List<WheelSegmentData> segments;
  final double size;

  /// Winning segment after the wheel has stopped.
  final int? lit;

  @override
  Widget build(BuildContext context) {
    final n = segments.length, sweep = 2 * math.pi / n, r = size / 2;
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _DiscPainter(n, lit))),
        for (final (i, s) in segments.indexed)
          Positioned.fill(
            child: Transform.rotate(
              angle: i * sweep,
              child: Align(
                alignment: const Alignment(0, -.9),
                child: SizedBox(
                  width: r * .58,
                  height: r * .54,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.label,
                          maxLines: 1,
                          textScaler: TextScaler.noScaling,
                          style: AppText.ui(
                            12,
                            weight: 700,
                            color: i.isEven ? AppColors.ink : AppColors.creamText,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        ArtIcon(
                          s.booster != null ? ArtIcon.booster(s.booster!) : (s.coins >= 100 ? Art.coins : Art.coin),
                          size: 32,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DiscPainter extends CustomPainter {
  _DiscPainter(this.n, this.lit);
  final int n;
  final int? lit;

  // Cream, amber, cream, green. The amber is dark enough for cream text.
  static const _fills = [
    [Color(0xFFF7EFDC), Color(0xFFE9DDC0)],
    [Color(0xFFA5651F), Color(0xFF8F561A)],
    [Color(0xFFF7EFDC), Color(0xFFE9DDC0)],
    [Color(0xFF247A50), Color(0xFF1B5F3D)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    final box = Rect.fromCircle(center: c, radius: r);
    final sweep = 2 * math.pi / n;
    final line = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 2;
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 - sweep / 2 + i * sweep;
      canvas.drawArc(
        box,
        start,
        sweep,
        true,
        Paint()..shader = RadialGradient(colors: _fills[i % 4]).createShader(box),
      );
      if (i == lit) {
        canvas.drawArc(box, start, sweep, true, Paint()..color = const Color(0x66FFCD5A));
      }
    }
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 - sweep / 2 + i * sweep;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r, line);
    }
    canvas.drawCircle(
      c,
      r - 1,
      Paint()
        ..color = AppColors.goldLo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(c, r * .17, Paint()..color = AppColors.goldLo);
    canvas.drawCircle(
      c,
      r * .15,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.45),
          colors: [Color(0xFFFFF3C8), Color(0xFFE6BE69), Color(0xFFA87428)],
          stops: [0, .5, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * .15)),
    );
  }

  @override
  bool shouldRepaint(_DiscPainter o) => o.n != n || o.lit != lit;
}

class _OddsSheet extends StatelessWidget {
  const _OddsSheet({required this.segments, required this.onClose});
  final List<WheelSegmentData> segments;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: ColoredBox(
      color: AppColors.scrim,
      child: PopupCard(
        children: [
          InkHeading(context.l10n.prizeOdds, size: 28),
          const SizedBox(height: 4),
          const Flourish(),
          const SizedBox(height: 12),
          for (final s in segments)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(s.label, style: AppText.nunito(15))),
                  Text('${(s.odds * 100).toStringAsFixed(s.odds * 100 % 1 == 0 ? 0 : 1)}%', style: AppText.fredoka(15)),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Text(
            context.l10n.wheelOddsNote,
            textAlign: TextAlign.center,
            style: AppText.nunito(12, weight: 700, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          GameButton(label: context.l10n.close, tone: ButtonTone.cream, height: 48, onTap: onClose),
        ],
      ),
    ),
  );
}
