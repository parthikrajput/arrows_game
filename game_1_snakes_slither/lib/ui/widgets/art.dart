// OWNER: UI agent. Game pictures (assets/images/icons, pip) and line icons.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../contracts/view_models.dart';
import '../theme/tokens.dart';

const _flower =
    '<svg viewBox="0 0 48 48"><g transform="translate(24 24)"><g fill="#F48FB1" stroke="#C2457E" stroke-width="1"><ellipse rx="7" ry="13" cy="-10"/><ellipse rx="7" ry="13" cy="-10" transform="rotate(60)"/><ellipse rx="7" ry="13" cy="-10" transform="rotate(120)"/><ellipse rx="7" ry="13" cy="-10" transform="rotate(180)"/><ellipse rx="7" ry="13" cy="-10" transform="rotate(240)"/><ellipse rx="7" ry="13" cy="-10" transform="rotate(300)"/></g><circle r="7" fill="#FFD84A" stroke="#C98200" stroke-width="1.2"/></g></svg>';
const _tortoise =
    '<svg viewBox="0 0 64 64"> <defs> <radialGradient id="ttShell" cx="0.45" cy="0.3" r="0.8"><stop offset="0" stop-color="#C9A27E"></stop><stop offset="0.6" stop-color="#8D6E50"></stop><stop offset="1" stop-color="#5D4037"></stop></radialGradient> <radialGradient id="ttSkin" cx="0.38" cy="0.3" r="0.8"><stop offset="0" stop-color="#E6F4C8"></stop><stop offset="0.6" stop-color="#A9CF7A"></stop><stop offset="1" stop-color="#6E9A45"></stop></radialGradient>  </defs> <ellipse cx="35" cy="57" rx="25" ry="3.4" fill="#1B2B1F" opacity="0.3"></ellipse> <ellipse cx="20" cy="53" rx="5.4" ry="3.6" fill="url(#ttSkin)" stroke="#4E7A2C" stroke-width="1.2"></ellipse> <ellipse cx="50" cy="53" rx="5.4" ry="3.6" fill="url(#ttSkin)" stroke="#4E7A2C" stroke-width="1.2"></ellipse> <path d="M15 47 Q 16 17 39 17 Q 61 17 61 47 Z" fill="url(#ttShell)" stroke="#4A2F1E" stroke-width="1.6" stroke-linejoin="round"></path> <path d="M29 21 L25 33 L31 43 M39 18 V31 M49 21 L53 33 L47 43 M25 33 H53 M31 43 H47 M31 31 L39 31 L47 31" fill="none" stroke="#4A2F1E" stroke-width="1.3" stroke-linejoin="round" opacity="0.7"></path> <path d="M27 22 Q 36 17 46 21" fill="none" stroke="#F1DCC2" stroke-width="2" stroke-linecap="round" opacity="0.6"></path> <rect x="13" y="44" width="50" height="6" rx="3" fill="#E7D5BE" stroke="#4A2F1E" stroke-width="1.2"></rect> <circle cx="13" cy="33" r="10" fill="url(#ttSkin)" stroke="#4E7A2C" stroke-width="1.4"></circle> <path d="M5 27 Q 9 24 14 25" fill="none" stroke="#FFFFFF" stroke-width="1.4" stroke-linecap="round" opacity="0.7"></path> <circle cx="9.3" cy="31" r="3.4" fill="#E3F2FD" fill-opacity="0.75" stroke="#3E2723" stroke-width="1.1"></circle> <circle cx="17" cy="31" r="3.4" fill="#E3F2FD" fill-opacity="0.75" stroke="#3E2723" stroke-width="1.1"></circle> <path d="M12.7 31 H13.6" stroke="#3E2723" stroke-width="1.1"></path> <circle cx="9.7" cy="31.5" r="1.1" fill="#1B2B1F"></circle><circle cx="17.4" cy="31.5" r="1.1" fill="#1B2B1F"></circle> <path d="M6.5 27.5 Q 9.3 26.3 12 27.3 M14.5 27.3 Q 17.2 26.3 19.8 27.5" fill="none" stroke="#FFFFFF" stroke-width="1.2" stroke-linecap="round"></path> <path d="M9.5 38 Q 13 40.5 16.5 38" fill="none" stroke="#1B2B1F" stroke-width="1.3" stroke-linecap="round"></path> </svg>';

enum Art {
  coin('coin'),
  coins('coins'),
  star('star'),
  starEmpty('star'),
  heart('heart'),
  heartEmpty('heart'),
  gift('gift'),
  map('map'),
  spin('spin'),
  chest('shop'),
  daily('daily'),
  flower(null),
  shell('shell'),
  hint('firefly'),
  shield('shield'),
  hammer('hammer'),
  crown('crown'),
  flame('flame'),
  lock('lock'),
  facePip('face_pip'),
  tortoise(null);

  const Art(this.file);
  final String? file;
}

/// One game picture from assets/images/icons. Hidden from screen readers.
class ArtIcon extends StatelessWidget {
  const ArtIcon(this.art, {super.key, this.size = 24, this.dim = false});
  final Art art;
  final double size;
  final bool dim;

  static Art booster(Booster b) => switch (b) {
    Booster.hint => Art.hint,
    Booster.shield => Art.shield,
    Booster.hammer => Art.hammer,
  };

  @override
  Widget build(BuildContext context) {
    final file = art.file;
    final empty = art == Art.starEmpty || art == Art.heartEmpty;
    Widget pic = file == null
        ? SvgPicture.string(art == Art.flower ? _flower : _tortoise, width: size, height: size)
        : Image.asset(
            'assets/images/icons/$file.webp',
            width: size,
            height: size,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(1, 256),
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          );
    if (dim || empty) {
      pic = Opacity(
        opacity: empty ? .38 : .55,
        child: ColorFiltered(colorFilter: const ColorFilter.matrix(_grey), child: pic),
      );
    }
    return ExcludeSemantics(child: pic);
  }

  static const _grey = <double>[
    .33, .59, .11, 0, 0, //
    .33, .59, .11, 0, 0,
    .33, .59, .11, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// The snake mascot's moving pictures.
enum PipPose { rise, idle, happy, curious, sad, hero }

/// Pip in one [pose], [width] wide (the picture is 440 × 484). Shows the
/// still picture with Reduce Motion, Battery Saver and on Low tier phones.
class PipView extends StatelessWidget {
  const PipView(this.pose, {super.key, required this.width});
  final PipPose pose;
  final double width;

  /// Set by the app from the quality profile (Low tier, Battery Saver).
  static bool stillOnly = false;

  static String still(PipPose p) => 'assets/images/pip/still_${p.name}.webp';

  @override
  Widget build(BuildContext context) {
    final height = width * 484 / 440;
    Widget img(String path, [ImageFrameBuilder? frame]) => Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.fill,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
      frameBuilder: frame,
    );
    final rest = img(still(pose));
    if (stillOnly || AppMotion.reduced(context)) return rest;
    // The still stays until the first moving frame is decoded.
    return img('assets/images/pip/${pose.name}.webp', (_, child, frame, _) => frame == null ? rest : child);
  }
}

/// Simple line icons from the canvas (24 × 24 grid, stroke 2).
enum LineIcon {
  home,
  shop,
  ranks,
  map,
  settings,
  gear,
  back,
  pause,
  play,
  lock,
  sound,
  music,
  haptics,
  close,
  video,
  contrast,
  motion,
  star,
}

class LineIconView extends StatelessWidget {
  const LineIconView(this.icon, {super.key, this.size = 22, this.color = AppColors.ink, this.outlined = false});
  final LineIcon icon;
  final double size;
  final Color color;

  /// Thin dark edge, for gold icons on sage.
  final bool outlined;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _LinePainter(icon, color, outlined)),
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.icon, this.color, this.outlined);
  final LineIcon icon;
  final Color color;
  final bool outlined;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    if (outlined) _draw(canvas, const Color(0xFF8A6424), 3.2);
    _draw(canvas, color, 2);
  }

  void _draw(Canvas canvas, Color color, double width) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    switch (icon) {
      case LineIcon.home:
        final p = Path()
          ..moveTo(4, 11)
          ..lineTo(12, 4)
          ..lineTo(20, 11)
          ..lineTo(20, 20)
          ..lineTo(14, 20)
          ..lineTo(14, 14)
          ..lineTo(10, 14)
          ..lineTo(10, 20)
          ..lineTo(4, 20)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
      case LineIcon.shop:
        canvas.drawPath(
          Path()
            ..moveTo(5, 8)
            ..lineTo(19, 8)
            ..lineTo(18, 20)
            ..lineTo(6, 20)
            ..close(),
          stroke,
        );
        canvas.drawArc(const Rect.fromLTWH(9, 3, 6, 6), math.pi, math.pi, false, stroke);
        canvas.drawLine(const Offset(9, 6), const Offset(9, 8), stroke);
        canvas.drawLine(const Offset(15, 6), const Offset(15, 8), stroke);
      case LineIcon.ranks:
        for (final r in const [
          Rect.fromLTRB(4, 13, 9, 20),
          Rect.fromLTRB(9.5, 8, 14.5, 20),
          Rect.fromLTRB(15, 11, 20, 20),
        ]) {
          canvas.drawRect(r, stroke);
        }
      case LineIcon.map:
        canvas.drawPath(
          Path()
            ..moveTo(3, 6.5)
            ..lineTo(9, 4)
            ..lineTo(15, 6.5)
            ..lineTo(21, 4)
            ..lineTo(21, 17.5)
            ..lineTo(15, 20)
            ..lineTo(9, 17.5)
            ..lineTo(3, 20)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(9, 4), const Offset(9, 17.5), stroke);
        canvas.drawLine(const Offset(15, 6.5), const Offset(15, 20), stroke);
      case LineIcon.settings:
        canvas.drawCircle(const Offset(12, 12), 3.2, stroke);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(const Offset(12, 12) + d * 7.2, const Offset(12, 12) + d * 9.2, stroke);
        }
      case LineIcon.gear:
        final teeth = Path();
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          teeth.addRect(
            Rect.fromCenter(center: Offset(12 + math.cos(a) * 8.2, 12 + math.sin(a) * 8.2), width: 3.4, height: 3.4),
          );
        }
        canvas.drawPath(teeth, fill);
        canvas.drawCircle(const Offset(12, 12), 7, fill);
        canvas.drawCircle(const Offset(12, 12), 3, Paint()..color = const Color(0xFFFFFEF8));
      case LineIcon.back:
        canvas.drawPath(
          Path()
            ..moveTo(15, 5)
            ..lineTo(8, 12)
            ..lineTo(15, 19),
          stroke..strokeWidth = 3,
        );
      case LineIcon.pause:
        canvas.drawRRect(RRect.fromLTRBR(5, 4, 10, 20, const Radius.circular(1.5)), fill);
        canvas.drawRRect(RRect.fromLTRBR(14, 4, 19, 20, const Radius.circular(1.5)), fill);
      case LineIcon.play:
        final p = Path()
          ..moveTo(7, 4.5)
          ..lineTo(19.5, 12)
          ..lineTo(7, 19.5)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
      case LineIcon.lock:
        canvas.drawRRect(RRect.fromLTRBR(5, 10, 19, 21, const Radius.circular(3)), fill);
        canvas.drawArc(const Rect.fromLTWH(8, 3.5, 8, 8), math.pi, math.pi, false, stroke..strokeWidth = 2.4);
        canvas.drawLine(const Offset(8, 7.5), const Offset(8, 10), stroke);
        canvas.drawLine(const Offset(16, 7.5), const Offset(16, 10), stroke);
      case LineIcon.sound:
        canvas.drawPath(
          Path()
            ..moveTo(4, 9.5)
            ..lineTo(8, 9.5)
            ..lineTo(13, 5)
            ..lineTo(13, 19)
            ..lineTo(8, 14.5)
            ..lineTo(4, 14.5)
            ..close(),
          fill,
        );
        canvas.drawArc(const Rect.fromLTWH(11, 8, 8, 8), -math.pi / 3, 2 * math.pi / 3, false, stroke);
      case LineIcon.music:
        canvas.drawLine(const Offset(9, 17), const Offset(9, 5), stroke);
        canvas.drawLine(const Offset(9, 5), const Offset(19, 3), stroke);
        canvas.drawLine(const Offset(19, 3), const Offset(19, 15), stroke);
        canvas.drawCircle(const Offset(6.5, 17.5), 2.6, fill);
        canvas.drawCircle(const Offset(16.5, 15.5), 2.6, fill);
      case LineIcon.haptics:
        canvas.drawRRect(RRect.fromLTRBR(8, 3, 16, 21, const Radius.circular(2.4)), stroke);
        canvas.drawLine(const Offset(4, 8), const Offset(4, 16), stroke);
        canvas.drawLine(const Offset(20, 8), const Offset(20, 16), stroke);
      case LineIcon.video:
        canvas.drawRRect(RRect.fromLTRBR(2.5, 6, 16.5, 18, const Radius.circular(3)), fill);
        canvas.drawPath(
          Path()
            ..moveTo(17.5, 10.5)
            ..lineTo(21.5, 7.5)
            ..lineTo(21.5, 16.5)
            ..lineTo(17.5, 13.5)
            ..close(),
          fill,
        );
      case LineIcon.contrast:
        canvas.drawCircle(const Offset(12, 12), 8.5, stroke);
        canvas.drawArc(const Rect.fromLTWH(3.5, 3.5, 17, 17), -math.pi / 2, math.pi, true, fill);
      case LineIcon.motion:
        for (final y in const [8.0, 12.0, 16.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(3, y)
              ..cubicTo(7, y - 3, 9, y + 3, 13, y)
              ..cubicTo(17, y - 3, 19, y + 3, 21, y),
            stroke,
          );
        }
      case LineIcon.star:
        final p = Path();
        for (var k = 0; k < 10; k++) {
          final a = -math.pi / 2 + k * math.pi / 5;
          final r = k.isEven ? 10.0 : 4.4;
          final o = Offset(12 + math.cos(a) * r, 12.6 + math.sin(a) * r);
          k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(p..close(), fill);
      case LineIcon.close:
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke..strokeWidth = 2.6);
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), stroke);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.icon != icon || o.color != color || o.outlined != outlined;
}
