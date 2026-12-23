// OWNER: UI agent. Shared pieces of the moss and stone look: buttons, cards,
// pills, paper backgrounds and small motions. Values: design-system spec §7.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../contracts/ui_feedback.dart';
import '../intro/intro_stage.dart';
import '../theme/tokens.dart';
import 'art.dart';
import '../l10n.dart';

/// Press-down feedback used by every tappable canvas element (.ss-press).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.semanticLabel, this.sound = true});
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool sound;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: enabled
            ? () {
                final fb = UiFeedback.of(context);
                if (widget.sound) fb.sound(UiSound.tap);
                fb.haptic();
                widget.onTap!();
              }
            : null,
        child: AnimatedSlide(
          duration: AppMotion.press,
          curve: Curves.easeOutBack,
          offset: Offset(0, _down ? .03 : 0),
          child: AnimatedScale(
            duration: AppMotion.press,
            curve: Curves.easeOutBack,
            scale: _down ? .97 : 1,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// A light band that sweeps across a button every 6 s.
class ShineSweep extends StatefulWidget {
  const ShineSweep({super.key, required this.radius});
  final BorderRadius radius;
  @override
  State<ShineSweep> createState() => _ShineSweepState();
}

class _ShineSweepState extends State<ShineSweep> with SingleTickerProviderStateMixin {
  // The band crosses in 2.1 s, then waits 3.9 s. Only the crossing runs the
  // ticker; the wait is a plain timer, so an idle button costs no frames.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2100));
  Timer? _wait;

  bool get _off => AppMotion.reduced(context) || PipView.stillOnly;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_off) {
      _stop();
    } else if (!_c.isAnimating && _wait == null) {
      _sweep();
    }
  }

  void _sweep() {
    _wait = null;
    if (!mounted) return;
    _c.forward(from: 0).whenComplete(() {
      if (mounted && !_off) _wait = Timer(const Duration(milliseconds: 3900), _sweep);
    });
  }

  void _stop() {
    _wait?.cancel();
    _wait = null;
    _c.stop();
    _c.value = 1;
  }

  @override
  void dispose() {
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_off) return const SizedBox.shrink();
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: widget.radius,
        child: LayoutBuilder(
          builder: (_, box) => AnimatedBuilder(
            animation: _c,
            builder: (_, _) {
              final t = Curves.easeInOut.transform(_c.value);
              final w = box.maxWidth * .4;
              return Stack(
                children: [
                  Positioned(
                    left: -w * 1.2 + (box.maxWidth + w * 2.4) * t,
                    top: 0,
                    bottom: 0,
                    width: w,
                    child: Transform(
                      transform: Matrix4.skewX(-.36),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0x00FFF3C8), Color(0x40FFF3C8), Color(0x00FFF3C8)]),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A filled shape with a thin gold edge. Every card, pill and button of the
/// look is built on it.
class GoldEdge extends StatelessWidget {
  const GoldEdge({
    super.key,
    required this.child,
    required this.fill,
    this.radius = 18,
    this.width = 2,
    this.shadow = AppShadows.soft,
    this.innerLine = 0,
    this.highlight = false,
  });
  final Widget child;
  final Gradient fill;
  final double radius;
  final double width;
  final List<BoxShadow> shadow;

  /// Distance of the second thin line from the edge; 0 = none.
  final double innerLine;

  /// Light line along the inside of the top edge.
  final bool highlight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(gradient: kGoldLine, borderRadius: BorderRadius.circular(radius), boxShadow: shadow),
    child: Padding(
      padding: EdgeInsets.all(width),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: fill, borderRadius: BorderRadius.circular(math.max(0, radius - width))),
        child: CustomPaint(
          painter: highlight || innerLine > 0
              ? _InsidePainter(math.max(0, radius - width), innerLine, highlight)
              : null,
          child: child,
        ),
      ),
    ),
  );
}

class _InsidePainter extends CustomPainter {
  const _InsidePainter(this.radius, this.inset, this.highlight);
  final double radius, inset;
  final bool highlight;
  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    if (highlight) {
      final r = RRect.fromRectAndRadius(box.deflate(.5), Radius.circular(radius));
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width, math.min(radius, size.height / 2)));
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = kGoldHighlightLine,
      );
      canvas.restore();
    }
    if (inset > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(box.deflate(inset), Radius.circular(math.max(0, radius - inset))),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AppColors.innerLine,
      );
    }
  }

  @override
  bool shouldRepaint(_InsidePainter o) => o.radius != radius || o.inset != inset || o.highlight != highlight;
}

/// green = the main action, gold = second action, cream = quiet (pale) button.
enum ButtonTone { green, cream, gold }

class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onTap,
    this.tone = ButtonTone.green,
    this.height = 56,
    this.fontSize,
    this.leading,
    this.shine = true,
    this.busy = false,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onTap;
  final ButtonTone tone;
  final double height;
  final double? fontSize;
  final Widget? leading;
  final bool shine;

  /// Shows a small ring in place of the label; the width stays.
  final bool busy;

  /// Fill the width given by the parent; off for small inline buttons.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final green = tone == ButtonTone.green, gold = tone == ButtonTone.gold;
    final size = fontSize ?? (green ? 22.0 : (gold ? 19.0 : 17.0));
    final fg = green ? AppColors.goldOnGreen : (gold ? AppColors.brownOnGold : AppColors.ink);
    final edge = green ? 3.0 : 2.0;
    final r = BorderRadius.circular(height / 2);
    // Small labels sit on a darker top, so they stay readable.
    final fill = green
        ? (size < 19
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.emeraldSmallTop, AppColors.emerald, AppColors.emeraldDeep],
                  stops: [0, .55, 1],
                )
              : kGreenButton)
        : (gold ? kGoldButton : kPale);
    return Pressable(
      onTap: enabled ? onTap : null,
      semanticLabel: label,
      child: Opacity(
        opacity: enabled || busy ? 1 : .45,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: GoldEdge(
            fill: fill,
            radius: height / 2,
            width: edge,
            highlight: true,
            shadow: !enabled
                ? const []
                : (green ? AppShadows.button : (gold ? AppShadows.goldButton : AppShadows.soft)),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (green)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: r,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(0, 1.7),
                            radius: 1.1,
                            colors: [Color(0x9937A067), Color(0x0037A067)],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (shine && enabled && green)
                  Positioned.fill(
                    child: RepaintBoundary(child: ShineSweep(radius: r)),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: height * .3),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: height - edge * 2),
                    child: Center(
                      widthFactor: expand ? null : 1,
                      heightFactor: 1,
                      child: busy
                          ? SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.6, color: fg),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (leading != null) ...[leading!, const SizedBox(width: 9)],
                                  Text(
                                    label,
                                    maxLines: 1,
                                    style: AppText.ui(size, weight: tone == ButtonTone.cream ? 500 : 700, color: fg)
                                        .copyWith(
                                          shadows: green
                                              ? const [
                                                  Shadow(
                                                    color: Color(0x8C06281A),
                                                    offset: Offset(0, 1.5),
                                                    blurRadius: 2,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pale stone card with a gold edge and a second thin line inside.
class StoneCard extends StatelessWidget {
  const StoneCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 18});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  @override
  Widget build(BuildContext context) => GoldEdge(
    fill: kCard,
    radius: radius,
    width: 2.5,
    innerLine: 4.5,
    shadow: AppShadows.card,
    child: Padding(padding: padding, child: child),
  );
}

/// Simple card for lists; same colours as [StoneCard] without the inner line.
class CreamCard extends StatelessWidget {
  const CreamCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 18,
    this.border,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Border? border;
  @override
  Widget build(BuildContext context) => border == null
      ? GoldEdge(
          fill: kCard,
          radius: radius,
          shadow: AppShadows.card,
          child: Padding(padding: padding, child: child),
        )
      : Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: kCard,
            borderRadius: BorderRadius.circular(radius),
            border: border,
            boxShadow: AppShadows.card,
          ),
          child: child,
        );
}

/// Pale pill for a timer, a label or a short fact.
class PlainPill extends StatelessWidget {
  const PlainPill({super.key, required this.text, this.leading, this.height = 34, this.fontSize = 15});
  final String text;
  final Widget? leading;
  final double height;
  final double fontSize;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: GoldEdge(
      fill: kPale,
      radius: height / 2,
      width: 1.5,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: height * .4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 7)],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text, maxLines: 1, style: AppText.ui(fontSize, weight: 700)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Sunken pill that shows a reward or a total.
class RewardWell extends StatelessWidget {
  const RewardWell({super.key, required this.child, this.height = 38});
  final Widget child;
  final double height;
  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: height),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
    decoration: BoxDecoration(
      gradient: kWell,
      borderRadius: BorderRadius.circular(height / 2),
      border: const Border(top: BorderSide(color: Color(0x38544420), width: 1.5)),
    ),
    child: child,
  );
}

/// Sunken box for a tip or a short note.
class TipBox extends StatelessWidget {
  const TipBox({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: AppColors.wellSoft, borderRadius: BorderRadius.circular(11)),
    child: child,
  );
}

/// Serif heading in gold with a dark edge (the edge carries the contrast).
/// Only for short titles.
class GoldHeading extends StatelessWidget {
  const GoldHeading(this.text, {super.key, this.size = 34});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: text,
    child: ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Stack(
          children: [
            Text(
              text,
              maxLines: 1,
              style: AppText.serif(size).copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = math.max(1.8, size * .055)
                  ..strokeJoin = StrokeJoin.round
                  ..color = AppColors.goldEdge,
                shadows: const [Shadow(color: Color(0x59503C10), offset: Offset(0, 3), blurRadius: 5)],
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: kGoldHeading.createShader,
              child: Text(text, maxLines: 1, style: AppText.serif(size, color: Colors.white)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dark olive serif heading, for popups and longer titles.
class InkHeading extends StatelessWidget {
  const InkHeading(this.text, {super.key, this.size = 30});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, textAlign: TextAlign.center, style: AppText.serif(size)),
  );
}

/// Gold divider under a title: a diamond, or two small leaves.
class Flourish extends StatelessWidget {
  const Flourish({super.key, this.width = 170, this.leaf = false});
  final double width;
  final bool leaf;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(width, 14), painter: _FlourishPainter(leaf)),
  );
}

class _FlourishPainter extends CustomPainter {
  const _FlourishPainter(this.leaf);
  final bool leaf;
  @override
  void paint(Canvas canvas, Size size) {
    const gold = Color(0xFFB58A3E);
    final c = size.center(Offset.zero);
    final fill = Paint()..color = gold;
    for (final s in const [-1.0, 1.0]) {
      final inner = leaf ? 26.0 : 13.0;
      canvas.drawPath(
        Path()
          ..addPolygon([c + Offset(s * inner, -1), c + Offset(s * size.width / 2, 0), c + Offset(s * inner, 1)], true),
        fill,
      );
      if (leaf) {
        for (final (x, y, a) in const [(7.0, 1.5, .5), (14.0, -1.5, -.5), (21.0, 1.0, .3)]) {
          canvas.save();
          canvas.translate(c.dx + s * x, c.dy + y);
          canvas.rotate(s * a);
          canvas.drawOval(const Rect.fromLTRB(-4, -1.8, 4, 1.8), fill);
          canvas.restore();
        }
      } else {
        canvas.drawCircle(c + Offset(s * 9, 0), 1.3, fill);
      }
    }
    if (!leaf) {
      canvas.drawPath(
        Path()..addPolygon([
          c + const Offset(0, -5),
          c + const Offset(5, 0),
          c + const Offset(0, 5),
          c + const Offset(-5, 0),
        ], true),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_FlourishPainter o) => o.leaf != leaf;
}

/// Gold ribbon with two tails: "Hard", "Level 37", the daily rule.
class Ribbon extends StatelessWidget {
  const Ribbon(this.text, {super.key, this.fontSize = 13});
  final String text;
  final double fontSize;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _RibbonPainter(),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 1.5, vertical: fontSize * .28),
      child: Text(text, maxLines: 1, style: AppText.ui(fontSize, weight: 700, color: AppColors.brownOnGold)),
    ),
  );
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final tail = Paint()..color = const Color(0xFFB98A3A);
    for (final (a, b) in [(0.0, 12.0), (w, w - 12)]) {
      final s = a == 0 ? 1 : -1;
      canvas.drawPath(
        Path()..addPolygon([
          Offset(a, 4),
          Offset(b, 4),
          Offset(b, h + 3),
          Offset(a, h + 3),
          Offset(a + 5.0 * s, h / 2 + 3),
        ], true),
        tail,
      );
    }
    final face = RRect.fromRectAndRadius(Rect.fromLTWH(7, 0, w - 14, h), const Radius.circular(3));
    canvas.drawRRect(face, Paint()..color = const Color(0xFFEBCB83));
    canvas.drawRRect(
      face.deflate(.5),
      Paint()
        ..color = const Color(0xFFB98A3A)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter o) => false;
}

/// Coin balance with the gold "+".
class CoinPill extends StatelessWidget {
  const CoinPill({super.key, required this.coins, this.onTap, this.dark = false});
  final int coins;
  final VoidCallback? onTap;

  /// Kept for older callers; the pill has one look now.
  final bool dark;
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: context.l10n.coinsCount(fmt(coins)),
    child: SizedBox(
      height: 42,
      child: GoldEdge(
        fill: kSageText,
        radius: 21,
        highlight: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ArtIcon(Art.coin, size: 24),
              const SizedBox(width: 6),
              Text(
                fmt(coins),
                style: AppText.ui(17, weight: 700, color: AppColors.creamText),
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
              ),
              if (onTap != null) ...[const SizedBox(width: 7), const PlusDot()] else const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Small gold circle with a plus.
class PlusDot extends StatelessWidget {
  const PlusDot({super.key, this.size = 24});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: kGoldButton,
      border: Border.all(color: AppColors.goldLo),
    ),
    child: CustomPaint(painter: _PlusPainter()),
  );
}

class _PlusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width * .27;
    final p = Paint()
      ..color = const Color(0xFF6B4A17)
      ..strokeWidth = size.width * .12
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c - Offset(r, 0), c + Offset(r, 0), p);
    canvas.drawLine(c - Offset(0, r), c + Offset(0, r), p);
  }

  @override
  bool shouldRepaint(_PlusPainter o) => false;
}

/// Round sage button with a gold edge (back, settings, home).
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.child, required this.onTap, required this.label, this.size = 44});
  final Widget child;
  final VoidCallback? onTap;
  final String label;
  final double size;
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    child: Padding(
      padding: EdgeInsets.all(math.max(0, (48 - size) / 2)),
      child: SizedBox.square(
        dimension: size,
        child: GoldEdge(
          fill: kSage,
          radius: size / 2,
          highlight: true,
          child: Center(
            child: child is LineIconView
                ? LineIconView(
                    (child as LineIconView).icon,
                    size: (child as LineIconView).size,
                    color: AppColors.iconGold,
                    outlined: true,
                  )
                : child,
          ),
        ),
      ),
    ),
  );
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.gold = true, this.height = 14, this.dark = false});
  final double value;

  /// Kept for older callers; the fill is always gold.
  final bool gold;
  final double height;

  /// Brown track (Splash) instead of the pale one.
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(height / 2),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark ? const [Color(0xFF5E431A), Color(0xFF86642D)] : const [AppColors.wellTop, AppColors.wellBottom],
      ),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: value.clamp(.04, 1),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(height / 2), gradient: kProgress),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

enum PaperStyle {
  /// Linen paper with soft moss in the corners.
  plain,

  /// The same with ferns at the bottom and leaves at the top.
  fern,

  /// Ready-made dimmed table, behind popups.
  table,
}

class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child, this.style = PaperStyle.plain});
  final Widget child;
  final PaperStyle style;

  static String path(PaperStyle s) => switch (s) {
    PaperStyle.plain => 'assets/images/bg/paper.webp',
    PaperStyle.fern => 'assets/images/bg/fern.webp',
    PaperStyle.table => 'assets/images/bg/table_dim.webp',
  };

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: style == PaperStyle.table ? AppColors.tableDim : AppColors.paper,
      image: DecorationImage(image: AssetImage(path(style)), fit: BoxFit.cover, filterQuality: FilterQuality.medium),
    ),
    child: child,
  );
}

/// Older name of [PaperBackground].
class CreamBackground extends StatelessWidget {
  const CreamBackground({super.key, required this.child, this.leaves = true});
  final Widget child;
  final bool leaves;
  @override
  Widget build(BuildContext context) => PaperBackground(child: child);
}

/// Pip on his carved stone, with moss, ferns and four small sparkles.
/// [width] is the width of the stone.
class PipOnStone extends StatelessWidget {
  const PipOnStone(this.pose, {super.key, this.width = 304, this.ferns = true, this.sparkles = true, this.pipKey});
  final PipPose pose;

  /// Marks Pip for the launch intro, which flies its own Pip to this place.
  final Key? pipKey;
  final double width;
  final bool ferns;
  final bool sparkles;

  /// Height of the whole group for a stone [width] wide.
  static double heightFor(double width) => width * 1.28;

  @override
  Widget build(BuildContext context) {
    final w = width, h = heightFor(w);
    Widget art(String name, double width, double left, double top) => Positioned(
      left: left,
      top: top,
      width: width,
      child: Image.asset(
        'assets/images/hero/$name.webp',
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
      ),
    );
    final pip = w * .888;
    return ExcludeSemantics(
      child: SizedBox(
        width: w,
        height: h,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            art('halo', w * 1.38, -w * .19, w * .65),
            if (ferns) art('ferns_base', w * 1.21, -w * .105, w * .64),
            art('stone', w, 0, w * .70),
            Positioned(
              left: (w - pip) / 2 - w * .005,
              top: 0,
              child: pipKey == null
                  ? PipView(pose, width: pip)
                  : IntroEntrance(
                      track: IntroTrack.pip,
                      child: KeyedSubtree(
                        key: pipKey,
                        child: PipView(pose, width: pip),
                      ),
                    ),
            ),
            if (sparkles) Positioned.fill(child: Sparkles(unit: w)),
          ],
        ),
      ),
    );
  }
}

/// Four small gold sparkles that fade in and out.
class Sparkles extends StatefulWidget {
  const Sparkles({super.key, required this.unit});
  final double unit;
  @override
  State<Sparkles> createState() => _SparklesState();
}

class _SparklesState extends State<Sparkles> {
  // A slow twinkle needs about 15 pictures a second, not one per screen
  // refresh (60–120): a timer drives it instead of a ticker.
  final _c = ValueNotifier<double>(0);
  Timer? _timer;
  final _clock = Stopwatch();

  bool get _off => AppMotion.reduced(context) || PipView.stillOnly;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_off) {
      _timer?.cancel();
      _timer = null;
    } else {
      _clock.start();
      _timer ??= Timer.periodic(const Duration(milliseconds: 66), (_) {
        _c.value = (_clock.elapsedMilliseconds % 2600) / 2600;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _off ? const SizedBox.shrink() : RepaintBoundary(child: CustomPaint(painter: _SparklePainter(_c, widget.unit)));
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t, this.w) : super(repaint: t);
  final ValueListenable<double> t;
  final double w;
  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, r, shift) in const [
      (.12, .22, 5.5, .0),
      (.84, .12, 6.5, .35),
      (.93, .42, 5.0, .6),
      (.06, .50, 4.5, .8),
    ]) {
      final a = .25 + .7 * (.5 + .5 * math.cos((t.value + shift) * 2 * math.pi));
      final c = Offset(w * x, w * y);
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r),
        Paint()..color = const Color(0xFFE6BE69).withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter o) => o.w != w;
}

/// Gentle up-down float (ssBob). Off when the system asks for less motion.
class Bob extends StatefulWidget {
  const Bob({super.key, required this.child, this.period = const Duration(milliseconds: 3600), this.distance = 7});
  final Widget child;
  final Duration period;
  final double distance;
  @override
  State<Bob> createState() => _BobState();
}

class _BobState extends State<Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context) || PipView.stillOnly) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // The child is drawn once into its own layer; each frame only moves it.
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: RepaintBoundary(child: widget.child),
    builder: (_, child) =>
        Transform.translate(offset: Offset(0, -widget.distance * Curves.easeInOut.transform(_c.value)), child: child),
  );
}

/// Scale-in with a small overshoot (ssPop), optionally delayed.
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero, this.onShown});
  final Widget child;
  final Duration delay;
  final VoidCallback? onShown;
  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _c.value = 1;
      return;
    }
    Future.delayed(widget.delay, () {
      if (!mounted) return;
      widget.onShown?.call();
      _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) {
      final t = _c.value;
      final s = t < .7 ? .6 + (1.06 - .6) * (t / .7) : 1.06 - .06 * ((t - .7) / .3);
      return Opacity(
        opacity: (t / .7).clamp(0, 1),
        child: Transform.scale(scale: s, child: child),
      );
    },
  );
}

/// Popup on paper with a gold edge. [hero] (Pip on his stone) overlaps the
/// top; [badge] is a small level pill on the top edge.
class PopupCard extends StatelessWidget {
  const PopupCard({
    super.key,
    required this.children,
    this.badge,
    this.hero,
    this.padding = const EdgeInsets.fromLTRB(24, 26, 24, 24),
  });
  final List<Widget> children;
  final String? badge;
  final Widget? hero;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final card = GoldEdge(
      fill: kCard,
      radius: 22,
      width: 3,
      shadow: AppShadows.popup,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.paper,
            image: DecorationImage(
              image: AssetImage('assets/images/bg/paper.webp'),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(AppColors.popupWash, BlendMode.srcOver),
            ),
          ),
          child: CustomPaint(
            painter: const _InsidePainter(19, 5, false),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: padding,
                child: SizedBox(
                  width: double.infinity,
                  child: Column(mainAxisSize: MainAxisSize.min, children: children),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
          child: PopIn(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hero != null) Transform.translate(offset: const Offset(0, 14), child: hero),
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    card,
                    if (badge != null)
                      Positioned(
                        top: -18,
                        child: Material(
                          type: MaterialType.transparency,
                          child: PlainPill(text: badge!, height: 36, fontSize: 16),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dimmed, softly blurred table behind popups (a ready-made picture).
class PopupScrim extends StatelessWidget {
  const PopupScrim({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => PaperBackground(
    style: PaperStyle.table,
    child: SafeArea(child: child),
  );
}

class CenteredColumn extends StatelessWidget {
  const CenteredColumn({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

String fmt(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// Back button, serif title and an optional control on the right.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, required this.onBack, this.trailing});
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
    child: SizedBox(
      height: 50,
      child: Row(
        children: [
          RoundButton(label: context.l10n.back, onTap: onBack, child: const LineIconView(LineIcon.back, size: 20)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: AppText.serif(24)),
              ),
            ),
          ),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    ),
  );
}

/// Tabs in a sunk stone well; the open tab is a green button.
class SegmentTabs<T> extends StatelessWidget {
  const SegmentTabs({super.key, required this.items, required this.value, required this.onPick});

  /// Value, key and label.
  final List<(T, Key, String)> items;
  final T value;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      gradient: kWell,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: AppColors.innerLine),
    ),
    child: Row(
      children: [
        for (final (v, key, label) in items)
          Expanded(
            child: Semantics(
              button: true,
              selected: v == value,
              child: Pressable(
                key: key,
                onTap: () => onPick(v),
                semanticLabel: label,
                child: SizedBox(
                  height: 40,
                  child: v == value
                      ? GoldEdge(
                          fill: kGreenButton,
                          radius: 12,
                          child: Center(child: _label(label, true)),
                        )
                      : Center(child: _label(label, false)),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _label(String s, bool on) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(s, style: AppText.ui(15, weight: 700, color: on ? AppColors.goldOnGreen : AppColors.inkMuted)),
    ),
  );
}
