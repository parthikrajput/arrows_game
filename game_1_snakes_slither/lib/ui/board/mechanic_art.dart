// OWNER: UI agent. Board art for every Phase 1 mechanic (M002–M049) and the
// snake markers, in board units (one cell = 10 units, cell x spans
// x*10 .. x*10+10, the same grid BoardPainter uses). Looks and states:
// specs/ui/obstacle-look-moss-stone.md.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import 'board_art.dart';
import 'snake_painter.dart';

const _u = 10.0;

Offset _c(Cell c) => Offset(c.x * _u + _u / 2, c.y * _u + _u / 2);
Rect _r(Cell c, [double inset = .8]) =>
    Rect.fromLTWH(c.x * _u + inset, c.y * _u + inset, _u - 2 * inset, _u - 2 * inset);

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

SnakeColor? _snakeColor(String name) => SnakeColor.values.asNameMap()[name];

Color mechColor(String name) {
  final c = _snakeColor(name);
  return c == null ? AppColors.gold : AppColors.snakePalette(c).body;
}

/// Marker colours (spec §2).
abstract final class _Tag {
  static const ice = Color(0xFF24607A);
  static const twin = Color(0xFF3E6B4B);
  static const order = Color(0xFF1B5E3C);
  static const count = Color(0xFFA84A08);
  static const countLow = Color(0xFFA3230F);
  static const paw = Color(0xFF6A3A14);
  static const quiet = Color(0xFF5C7861);
  static const hp = Color(0xFF7C1717);
  static const text = Color(0xFFFFF9E8);
  static const glyph = Color(0xFFF6DB92);
  static const rim = Color(0xFFE3BE6C);
}

const _badgeR = 2.15;

/// Round marker with a gold rim. [text] or [glyph] goes inside.
void _badge(Canvas canvas, Offset at, Color bg, {String? text, void Function(Canvas c)? glyph, double r = _badgeR}) {
  canvas.drawCircle(
    at + const Offset(0, .3),
    r + .1,
    Paint()
      ..color = const Color(0x8C281C08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .4),
  );
  canvas.drawCircle(at, r, _fill(_Tag.rim));
  canvas.drawCircle(at, r * .85, _fill(bg));
  if (text != null) _text(canvas, at, text, text.length > 1 ? r * 1.05 : r * 1.25, _Tag.text);
  if (glyph != null) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    glyph(canvas);
    canvas.restore();
  }
}

void _text(Canvas canvas, Offset at, String text, double size, Color color) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: AppText.uiFont,
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
}

/// Wide marker for words ("HP 3").
void _pill(Canvas canvas, Offset at, String text, Color bg, {double size = 2.5}) {
  final w = text.length * size * .58 + 2.2, h = size * 1.7;
  final r = RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: w, height: h), Radius.circular(h / 2));
  canvas.drawRRect(r, _fill(_Tag.rim));
  canvas.drawRRect(r.deflate(.35), _fill(bg));
  _text(canvas, at, text, size, _Tag.text);
}

Offset _dv(Dir? d) => d == null ? Offset.zero : Offset(d.dx.toDouble(), d.dy.toDouble());

const _topTypes = {'M010', 'M015', 'M033', 'M042', 'M049', 'M029', 'M030', 'M031'};

/// Draws [o] under the snakes ("floor" art) or above them ([top] = true:
/// bridges, petal cages, mist, hedges, the Mongoose). [idle] runs 0..1.
void paintObstacle(
  Canvas canvas,
  Obstacle o, {
  required bool top,
  required double idle,
  bool hammerMode = false,
  bool hint = false,
}) {
  if (_topTypes.contains(o.type) != top) return;
  if ((hammerMode && o.hammerable) || hint) {
    final a = .75 + .25 * math.sin(idle * 2 * math.pi);
    for (final c in o.cells) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(_r(c, .1), const Radius.circular(1.4)),
        Paint()
          ..color = AppColors.hintGlow.withValues(alpha: a)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
    }
  }
  final art = BoardArt.ready.value;
  if (art == null) {
    _plain(canvas, o);
  } else {
    _painted(canvas, art, o, idle);
  }
  _markers(canvas, o);
}

/// Shown for a moment before the pictures are ready.
void _plain(Canvas canvas, Obstacle o) {
  for (final c in o.cells) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(_r(c, 1), const Radius.circular(1.2)),
      _fill(o.open ? const Color(0x408B948A) : const Color(0xFF8B948A)),
    );
  }
}

void _painted(Canvas canvas, BoardArt art, Obstacle o, double idle) {
  void s(String name, Cell c, {double angle = 0, double alpha = 1, double scale = 1}) =>
      art.sprite(canvas, name, _c(c), _u, angle: angle, alpha: alpha, scale: scale);
  final first = o.cells.isEmpty ? const Cell(0, 0) : o.cells.first;
  final tone = (_snakeColor(o.color) ?? SnakeColor.yellow).name;
  final (minX, minY, maxX, maxY) = _bounds(o.cells);
  final middle = Offset((minX + maxX + 1) * _u / 2, (minY + maxY + 1) * _u / 2);
  switch (o.type) {
    case 'M002':
      art.log(canvas, middle, o.cells.length, _u, horizontal: maxX > minX || o.cells.length == 1);
    case 'M004' || 'M043':
      if (o.open) return;
      s(o.type == 'M004' ? 'cage' : 'knot', first);
      final lock = _c(first) + const Offset(0, .7);
      canvas.drawCircle(lock, 1.25, _fill(mechColor(o.color)));
      canvas.drawCircle(lock, 1.25, _line(const Color(0xFF54380C), .18));
      canvas.drawCircle(lock - const Offset(0, .2), .34, _fill(const Color(0xFF1C0F04)));
      canvas.drawLine(lock, lock + const Offset(0, .6), _line(const Color(0xFF1C0F04), .3));
    case 'M005':
      s('flower_$tone', first);
    case 'M006':
      s('way_${(o.arrow ?? Dir.up).name}', first);
    case 'M007':
      s(o.open ? 'lotus_open' : 'lotus', first, alpha: o.open ? .8 : 1);
    case 'M008' || 'M044':
      final ring = const ['burrow_gold', 'burrow_teal', 'burrow_ruby'][o.id % 3];
      for (final c in o.cells) {
        s(ring, c);
        if (o.type == 'M044') _turnArrow(canvas, _c(c), 2.0);
      }
    case 'M009':
      s(o.done.isNotEmpty && o.done.first ? 'lever_r' : 'lever_l', first);
      for (var g = 0; g < o.links.length; g++) {
        s(g < o.done.length && o.done[g] ? 'twig_open' : 'twig_closed', o.links[g]);
      }
    case 'M010':
      _mist(canvas, o, idle);
    case 'M013':
      s('lily', first);
    case 'M014':
      s(o.orient == '/' ? 'bump_a' : 'bump_b', first);
    case 'M015':
      s('rootbridge', first, angle: o.horizontal ? 0 : math.pi / 2);
    case 'M016':
      s('mound', first);
    case 'M018':
      s(o.open ? 'fern_r' : 'fern_l', first);
    case 'M019':
      s('plate', first);
      for (final g in o.links) {
        s(o.open ? 'gate_open' : 'gate_closed', g);
      }
    case 'M020':
      s('home', first);
    case 'M025':
      final dot = _fill(AppColors.gold);
      for (var i = 0; i < o.links.length; i++) {
        final a = _c(o.links[i]), b = _c(o.links[(i + 1) % o.links.length]);
        canvas.drawCircle(a, .6, dot);
        if ((b - a).distance > _u * 1.5) continue;
        for (var k = 1; k < 4; k++) {
          canvas.drawCircle(Offset.lerp(a, b, k / 4)!, .33, dot);
        }
      }
      final at = o.links.indexOf(first);
      final next = at < 0 || o.links.length < 2 ? Offset.zero : _c(o.links[(at + 1) % o.links.length]) - _c(first);
      s('beetle', first, angle: next == Offset.zero ? 0 : math.atan2(next.dy, next.dx) - math.pi / 2);
    case 'M026':
      for (var i = 0; i < o.cells.length; i++) {
        if (i >= o.done.length || !o.done[i]) s('gem', o.cells[i], scale: 1 + .03 * math.sin(idle * 2 * math.pi));
      }
    case 'M027':
      for (final c in o.cells) {
        s('vine', c);
      }
    case 'M029':
      for (final c in o.cells) {
        _edge(canvas, art, 'hedge', c, o.side);
      }
    case 'M030':
      for (final c in o.cells) {
        _edge(canvas, art, 'arch_$tone', c, o.side);
      }
    case 'M031':
      for (final c in o.cells) {
        _edge(canvas, art, 'hedge', c, o.side, gap: o.open);
      }
    case 'M033':
      for (final c in o.cells) {
        s('petal_$tone', c);
      }
    case 'M034':
      art.bigSprite(canvas, BigSprite.stump, middle, _u);
    case 'M035':
      for (final c in o.cells) {
        s('nest', c, angle: o.open ? .08 * math.sin(idle * 6 * math.pi) : 0);
      }
    case 'M036':
      for (var i = 0; i < o.cells.length; i++) {
        if (i >= o.done.length || !o.done[i]) s('berry', o.cells[i]);
      }
    case 'M037':
      s('mud', first);
    case 'M038':
      s('pad', first);
    case 'M042':
      s(o.open ? 'twig_broken' : 'twigbridge', first, angle: o.open || o.horizontal ? 0 : math.pi / 2);
    case 'M045':
      s('gear', first);
    case 'M049':
      final size = maxX - minX + 1;
      final bob = Offset(0, .15 * math.sin(idle * 2 * math.pi));
      if (size >= 3) {
        art.bigSprite(canvas, BigSprite.king, middle + bob, _u * size / 3);
      } else {
        art.bigSprite(canvas, BigSprite.mongoose, middle + bob, _u * size / 2);
      }
    default:
      _badge(canvas, _c(first), _Tag.quiet, text: '?');
  }
}

/// Counts and hints that always stay readable on top of the picture.
void _markers(Canvas canvas, Obstacle o) {
  if (o.cells.isEmpty) return;
  final at = _c(o.cells.first);
  const corner = Offset(3.1, -3.1);
  switch (o.type) {
    case 'M043' when !o.open:
      _badge(canvas, at + corner, _Tag.paw, text: '${o.value}');
    case 'M007' when !o.open:
      _badge(canvas, at + corner, _countColor(o.value), text: '${o.value}');
    case 'M016':
      _badge(canvas, at + corner, _Tag.paw, text: '${o.value}');
    case 'M027':
      _badge(canvas, _c(o.cells.last) + corner, _countColor(o.value), text: '${o.value}');
    case 'M031' when o.open:
      _badge(canvas, at + _dv(o.side) * 5.6, _countColor(o.value), text: '${o.value}');
    case 'M010':
      final (minX, minY, maxX, maxY) = _bounds(o.cells);
      _badge(canvas, Offset((minX + maxX + 1) * _u / 2, (minY + maxY + 1) * _u / 2), _Tag.quiet, text: '?', r: 2.7);
    case 'M049':
      final (minX, _, maxX, maxY) = _bounds(o.cells);
      _pill(canvas, Offset((minX + maxX + 1) * _u / 2, (maxY + 1) * _u - .9), 'HP ${o.value}', _Tag.hp);
  }
}

Color _countColor(int n) => n <= 3 ? _Tag.countLow : _Tag.count;

(int, int, int, int) _bounds(List<Cell> cells) {
  if (cells.isEmpty) return (0, 0, 0, 0);
  final xs = cells.map((c) => c.x), ys = cells.map((c) => c.y);
  return (xs.reduce(math.min), ys.reduce(math.min), xs.reduce(math.max), ys.reduce(math.max));
}

void _turnArrow(Canvas canvas, Offset c, double r) {
  const start = -math.pi / 2, sweep = math.pi * 1.35;
  final p = _line(_Tag.glyph, .5);
  canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, false, p);
  const e = start + sweep;
  final tip = c + Offset(math.cos(e), math.sin(e)) * r;
  final d = Offset(-math.sin(e), math.cos(e)), n = Offset(math.cos(e), math.sin(e));
  canvas.drawPath(Path()..addPolygon([tip + d * 1.1, tip + n * .75, tip - n * .75], true), _fill(_Tag.glyph));
}

/// Hedges and arches sit on the frame. [gap] opens the middle of a hedge.
void _edge(Canvas canvas, BoardArt art, String name, Cell cell, Dir? side, {bool gap = false}) {
  final d = side ?? Dir.up;
  // The picture is the top edge, its plants .21 cell outside. Other edges
  // keep the light from the upper left: shifted, or turned once.
  final out = d == Dir.down || d == Dir.left ? _u * .92 : _u / 2;
  final at = _c(cell) + _dv(d) * out;
  canvas.save();
  canvas.translate(at.dx, at.dy);
  if (d == Dir.left || d == Dir.right) canvas.rotate(math.pi / 2);
  if (gap) {
    canvas.clipPath(
      Path()
        ..addRect(const Rect.fromLTRB(-7, -7, -2.6, 7))
        ..addRect(const Rect.fromLTRB(2.6, -7, 7, 7)),
    );
  }
  art.sprite(canvas, name, Offset.zero, _u);
  canvas.restore();
}

/// Soft cloud that fully hides what is under it.
void _mist(Canvas canvas, Obstacle o, double idle) {
  // A thick cloud of round puffs. Puffs on the outer edges stand a little
  // past the cells, so the patch reads as a cloud, not a box.
  final cells = o.cells.toSet();
  final rnd = math.Random(o.id * 31 + 7);
  final drift = math.sin(idle * 2 * math.pi);
  final puffs = <(Offset, double, double)>[]; // centre, radius, sway
  for (final c in o.cells) {
    final mid = _c(c);
    for (final dx in const [-3.0, 0.0, 3.0]) {
      for (final dy in const [-3.0, 0.0, 3.0]) {
        puffs.add((
          mid + Offset(dx + (rnd.nextDouble() - .5) * 1.4, dy + (rnd.nextDouble() - .5) * 1.4),
          3.0 + rnd.nextDouble() * 1.3,
          rnd.nextDouble() - .5,
        ));
      }
    }
    for (final (nx, ny) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      if (cells.contains(Cell(c.x + nx, c.y + ny))) continue;
      final out = Offset(nx.toDouble(), ny.toDouble()), along = Offset(-out.dy, out.dx);
      for (final k in const [-3.2, 0.0, 3.2]) {
        puffs.add((
          mid + out * (3.6 + rnd.nextDouble() * .5) + along * (k + (rnd.nextDouble() - .5)),
          2.3 + rnd.nextDouble() * 1.1,
          rnd.nextDouble() - .5,
        ));
      }
    }
  }
  Offset at((Offset, double, double) p) => p.$1 + Offset(p.$3 * .5 * drift, 0);

  // Soft shadow on the stone.
  final shade = Path();
  for (final p in puffs) {
    shade.addOval(Rect.fromCircle(center: at(p) + const Offset(.5, 1.3), radius: p.$2));
  }
  canvas.drawPath(
    shade,
    Paint()
      ..color = const Color(0x4D3C3C28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
  );
  // Nothing under the mist may show through.
  for (final c in o.cells) {
    canvas.drawRRect(RRect.fromRectAndRadius(_r(c, .6), const Radius.circular(2)), _fill(const Color(0xFFE4EAE2)));
  }
  // Grey-green undersides, then the white body of each puff.
  for (final p in puffs) {
    canvas.drawCircle(at(p) + const Offset(0, .8), p.$2, _fill(const Color(0xFFCDD6CB)));
  }
  for (final p in puffs) {
    final c = at(p), r = p.$2;
    canvas.drawCircle(
      c,
      r * .96,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.3, -.45),
          radius: .95,
          colors: const [Color(0xFFFFFFFF), Color(0xFFF7F9F5), Color(0xFFE1E8DF)],
          stops: const [0, .55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }
  // A few bright tops.
  for (final p in puffs.where((p) => p.$3 > .25)) {
    canvas.drawCircle(at(p) + Offset(-p.$2 * .3, -p.$2 * .38), p.$2 * .32, _fill(const Color(0xB3FFFFFF)));
  }
}

// ── under a snake ──

Path _icePath(Snake s) {
  // One block: the cells and the joins between them, merged.
  var ice = Path();
  final b = s.body;
  for (var i = 0; i < b.length; i++) {
    final part = Path()..addRRect(RRect.fromRectAndRadius(_r(b[i], .45), const Radius.circular(2.2)));
    if (i > 0) part.addRect(Rect.fromPoints(_c(b[i - 1]), _c(b[i])).inflate(4.05));
    ice = Path.combine(PathOperation.union, ice, part);
  }
  return ice;
}

/// Clear blue ice under a Frost Coil; the snake stays fully visible.
void paintSnakeGround(Canvas canvas, Snake s) {
  if (s.marks.frozen <= 0) return;
  final ice = _icePath(s);
  final box = ice.getBounds();
  canvas.drawPath(
    ice.shift(const Offset(.4, .9)),
    Paint()
      ..color = const Color(0x4024607A)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .7),
  );
  canvas.drawPath(
    ice,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: const [Color(0x8CE6F7FB), Color(0x73B5E1EC), Color(0x8C8CC8DA)],
      ).createShader(box),
  );
  canvas.save();
  canvas.clipPath(ice);
  // Frost along the rim and fine cracks inside.
  canvas.drawPath(ice, _line(const Color(0x99FFFFFF), 1.6)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .6));
  final rnd = math.Random(s.id * 17 + 3);
  final crack = _line(const Color(0x99FFFFFF), .14);
  for (final c in s.body) {
    for (var i = 0; i < 3; i++) {
      var at = _c(c) + Offset((rnd.nextDouble() - .5) * 8, (rnd.nextDouble() - .5) * 8);
      var a = rnd.nextDouble() * 6.3;
      final p = Path()..moveTo(at.dx, at.dy);
      for (var k = 0; k < 4; k++) {
        a += (rnd.nextDouble() - .5) * 1.4;
        at += Offset(math.cos(a), math.sin(a)) * 1.1;
        p.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(p, crack);
    }
  }
  canvas.restore();
  canvas.drawPath(ice, _line(const Color(0xB35C9DB5), .32));
}

/// The top of the ice over a Frost Coil: two soft shine streaks and a bright
/// edge, so the snake looks held inside the block.
void paintSnakeIceTop(Canvas canvas, Snake s) {
  if (s.marks.frozen <= 0) return;
  final ice = _icePath(s);
  final box = ice.getBounds();
  canvas.save();
  canvas.clipPath(ice);
  canvas.drawRect(box, _fill(const Color(0x1FD9F2F8)));
  final shine = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [
        Color(0x00FFFFFF),
        Color(0x59FFFFFF),
        Color(0x00FFFFFF),
        Color(0x00FFFFFF),
        Color(0x33FFFFFF),
        Color(0x00FFFFFF),
      ],
      stops: const [.18, .26, .34, .5, .56, .62],
    ).createShader(box);
  canvas.drawRect(box, shine);
  canvas.drawPath(ice.shift(const Offset(.35, .35)), _line(const Color(0xCCFFFFFF), .3));
  canvas.restore();
}

// ── snake markers ──

/// Vines, loops and outlines that belong on the body itself.
void paintSnakeWraps(Canvas canvas, Snake s, SnakeShape shape) {
  final m = s.marks;
  if (m.group > 0) _vineWrap(canvas, shape);
  if (m.growing) {
    final t = shape.points.last * _u, d = shape.tangents.last;
    canvas.drawOval(Rect.fromCenter(center: t + d * .8, width: 1.5, height: 1.5), _fill(const Color(0xFF9CBD68)));
    canvas.drawOval(Rect.fromCenter(center: t + d * .8, width: 1.5, height: 1.5), _line(const Color(0xFF54762E), .2));
  }
  if (m.lock == 'M021' || m.ghost) {
    final path = shape.outline(.12);
    final dash = _line(_Tag.text.withValues(alpha: m.ghost ? .95 : .6), m.ghost ? .35 : .22);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 1.9) {
        canvas.drawPath(metric.extractPath(d, d + 1), dash);
      }
    }
  }
}

void _vineWrap(Canvas canvas, SnakeShape s) {
  for (final f in const [.44, .52, .60]) {
    final k = (f * (s.points.length - 1)).round();
    final c = s.points[k] * _u, t = s.tangents[k], n = Offset(-t.dy, t.dx);
    final r = (s.radius(k * .04) + .03) * _u;
    final a = c + n * r + t * .4, b = c - n * r - t * .4, q = c + t * .7;
    for (final (w, col, o) in const [
      (.7, Color(0x8C14220A), .15),
      (.52, Color(0xFF35591F), .0),
      (.3, Color(0xFF6F9C40), -.06),
      (.1, Color(0xFFB4CF7C), -.13),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(a.dx + o, a.dy + o)
          ..quadraticBezierTo(q.dx + o, q.dy + o, b.dx + o, b.dy + o),
        _line(col, w),
      );
    }
  }
  final k = (.52 * (s.points.length - 1)).round();
  final c = s.points[k] * _u, t = s.tangents[k], n = Offset(-t.dy, t.dx);
  for (final side in const [-1.0, 1.0]) {
    final at = c + n * side * 1.9;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(math.atan2(n.dy * side, n.dx * side) + .5);
    const leaf = Rect.fromLTRB(-.2, -.45, 1.7, .45);
    canvas.drawOval(leaf.shift(const Offset(.12, .18)), _fill(const Color(0xFF2F5219)));
    canvas.drawOval(leaf, _fill(const Color(0xFF7FAE4A)));
    canvas.drawLine(const Offset(0, 0), const Offset(1.4, 0), _line(const Color(0xB3E1F0B4), .1));
    canvas.restore();
  }
}

/// Round markers: lock counts, keys, order numbers and variants. They sit on
/// the body, never on the head.
void paintSnakeMarks(Canvas canvas, Snake s, SnakeShape shape, {bool colourBlind = false}) {
  paintSnakeIceTop(canvas, s);
  final m = s.marks;
  final tags = <(Color, String?, void Function(Canvas)?)>[
    if (m.frozen > 0) (_Tag.ice, '${m.frozen}', null),
    if (m.keyColor != null)
      (
        _snakeColor(m.keyColor!) == null ? _Tag.paw : AppColors.snakePalette(_snakeColor(m.keyColor!)!).dark,
        null,
        _key,
      ),
    if (m.hatch > 0) (_Tag.order, '${m.hatch}', null),
    if (m.restless > 0) (_countColor(m.restless), '${m.restless}', null),
    if (m.group > 0) (_Tag.twin, '${m.group}', null),
    if (m.sleeping) (_Tag.quiet, 'Zz', null),
    if (m.hungry) (_Tag.text, null, _berryGlyph),
    if (m.chameleon) (_Tag.text, null, _wheel),
    if (m.guarded) (_Tag.paw, null, _paw),
    if (m.loop) (_Tag.paw, null, _lockGlyph),
  ];
  // One marker sits behind the neck, a second one near the tail.
  final spots = tags.length < 2 ? const [.62] : const [.45, .82, .64, .95];
  for (var i = 0; i < tags.length && i < spots.length; i++) {
    _badge(canvas, shape.at(spots[i]), tags[i].$1, text: tags[i].$2, glyph: tags[i].$3);
  }
  if (m.reverse) {
    final t = shape.tangents.last;
    _badge(
      canvas,
      shape.at(.97),
      _Tag.order,
      glyph: (c) {
        c.rotate(math.atan2(t.dy, t.dx));
        c.drawPath(
          Path()..addPolygon(const [
            Offset(1.35, 0), Offset(0, -1.1), Offset(0, -.42), Offset(-1.2, -.42), //
            Offset(-1.2, .42), Offset(0, .42), Offset(0, 1.1),
          ], true),
          _fill(const Color(0xFFFFF1C4)),
        );
      },
    );
  }
  if (colourBlind) _colourTag(canvas, shape.headAt * _u - shape.dir * .7, s.color);
}

void _key(Canvas c) {
  final p = _line(_Tag.glyph, .42);
  c.drawCircle(const Offset(-.72, 0), .58, p);
  c.drawLine(const Offset(-.14, 0), const Offset(1.35, 0), p);
  c.drawLine(const Offset(.68, 0), const Offset(.68, .72), p);
  c.drawLine(const Offset(1.22, 0), const Offset(1.22, .62), p);
}

void _paw(Canvas c) {
  final p = _fill(_Tag.glyph);
  c.drawOval(Rect.fromCenter(center: const Offset(0, .48), width: 1.55, height: 1.2), p);
  for (final o in const [Offset(-.97, -.2), Offset(-.36, -.86), Offset(.36, -.86), Offset(.97, -.2)]) {
    c.drawOval(Rect.fromCenter(center: o, width: .64, height: .76), p);
  }
}

void _berryGlyph(Canvas c) {
  c.drawCircle(const Offset(0, .25), 1.05, _fill(const Color(0xFFB81E34)));
  c.drawCircle(const Offset(-.3, -.05), .28, _fill(const Color(0x99FFFFFF)));
  c.drawOval(Rect.fromCenter(center: const Offset(.4, -1), width: 1.2, height: .6), _fill(const Color(0xFF55823A)));
}

void _wheel(Canvas c) {
  for (final (i, k) in const [SnakeColor.red, SnakeColor.green, SnakeColor.blue].indexed) {
    c.drawArc(
      const Rect.fromLTRB(-1.65, -1.65, 1.65, 1.65),
      -math.pi / 2 + i * math.pi * 2 / 3,
      math.pi * 2 / 3,
      true,
      _fill(AppColors.snake(k)),
    );
  }
}

void _lockGlyph(Canvas c) => _padlock(c, Offset.zero, .5);

/// Shape on the head in colour-blind mode, one per colour.
void _colourTag(Canvas canvas, Offset at, SnakeColor color) {
  canvas.drawCircle(at, 1.25, _fill(_Tag.text));
  canvas.drawCircle(at, 1.25, _line(const Color(0xFF2C2A18), .18));
  canvas.save();
  canvas.translate(at.dx, at.dy);
  final f = _fill(const Color(0xFF2C2A18)), l = _line(const Color(0xFF2C2A18), .28);
  switch (color) {
    case SnakeColor.red:
      canvas.drawCircle(Offset.zero, .62, f);
    case SnakeColor.green:
      canvas.drawOval(const Rect.fromLTRB(-.42, -.8, .42, .8), f);
    case SnakeColor.blue:
      for (final y in const [-.45, 0.0, .45]) {
        canvas.drawLine(Offset(-.6, y), Offset(.6, y), l);
      }
    case SnakeColor.yellow:
      canvas.drawPath(
        Path()..addPolygon(const [
          Offset(.2, -.85),
          Offset(-.55, .15),
          Offset(-.05, .15),
          Offset(-.2, .85),
          Offset(.55, -.15),
          Offset(.05, -.15),
        ], true),
        f,
      );
    case SnakeColor.purple:
      canvas.drawPath(
        Path()..addPolygon(const [Offset(0, -.8), Offset(.65, 0), Offset(0, .8), Offset(-.65, 0)], true),
        f,
      );
    case SnakeColor.orange:
      canvas.drawCircle(Offset.zero, .62, l);
      canvas.drawCircle(Offset.zero, .2, f);
    case SnakeColor.pink:
      canvas.drawPath(
        Path()
          ..moveTo(0, .75)
          ..cubicTo(-1.3, -.1, -.6, -1.05, 0, -.4)
          ..cubicTo(.6, -1.05, 1.3, -.1, 0, .75),
        f,
      );
    case SnakeColor.teal:
      canvas.drawPath(
        Path()
          ..moveTo(-.4, -.6)
          ..lineTo(.45, 0)
          ..lineTo(-.4, .6),
        l,
      );
  }
  canvas.restore();
}

/// Lock icon shown for 600 ms after a locked tap, with a word for the
/// reason so it never relies on colour alone.
void paintLockIcon(Canvas canvas, Offset at, String? reason, double alpha) {
  if (alpha <= 0) return;
  final hint = switch (reason) {
    'M003' => 'ice',
    'M010' => '?',
    'M012' => 'Zz',
    'M013' || 'M034' => 'turn',
    'M021' => 'ghost',
    'M028' => 'order',
    'M032' => 'under',
    'M033' => 'cage',
    _ => '',
  };
  canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: alpha));
  _padlock(canvas, at, 1.4);
  if (hint.isNotEmpty) _pill(canvas, at + const Offset(0, 4.8), hint, _Tag.quiet, size: 2.4);
  canvas.restore();
}

void _padlock(Canvas canvas, Offset at, double k) {
  const ink = Color(0xFF54380C);
  final body = Rect.fromCenter(center: at + Offset(0, 1 * k), width: 4.2 * k, height: 3.4 * k);
  canvas.drawArc(
    Rect.fromCenter(center: at - Offset(0, .6 * k), width: 2.8 * k, height: 3.4 * k),
    math.pi,
    math.pi,
    false,
    _line(ink, .7 * k),
  );
  final r = RRect.fromRectAndRadius(body, Radius.circular(.8 * k));
  canvas.drawRRect(r, Paint()..shader = kGoldButton.createShader(body));
  canvas.drawRRect(r, _line(ink, .4 * k));
  canvas.drawCircle(body.center, .5 * k, _fill(ink));
}

/// Picture of a mechanic for its intro card. Mechanics that live on a snake
/// (ice, vines, keys, …) have no obstacle, so null.
const _introSprites = {
  'M001': 'rock',
  'M004': 'cage',
  'M005': 'flower_green',
  'M006': 'way_right',
  'M007': 'lotus',
  'M008': 'burrow_gold',
  'M009': 'twig_closed',
  'M013': 'lily',
  'M014': 'bump_a',
  'M015': 'rootbridge',
  'M016': 'mound',
  'M018': 'fern_l',
  'M019': 'plate',
  'M020': 'home',
  'M025': 'beetle',
  'M026': 'gem',
  'M027': 'vine',
  'M029': 'hedge',
  'M030': 'arch_green',
  'M031': 'hedge',
  'M033': 'petal_green',
  'M035': 'nest',
  'M036': 'berry',
  'M037': 'mud',
  'M038': 'pad',
  'M042': 'twigbridge',
  'M043': 'knot',
  'M044': 'burrow_teal',
  'M045': 'gear',
};

/// Paints the mechanic [type] on one cell of size [cell] for the intro loop.
void paintIntroSprite(Canvas canvas, BoardArt art, String type, Offset at, double cell, double alpha) {
  switch (type) {
    case 'M002':
      canvas.save();
      canvas.translate(at.dx, at.dy);
      art.log(canvas, Offset.zero, 1, cell, horizontal: false);
      canvas.restore();
    case 'M034':
      art.bigSprite(canvas, BigSprite.stump, at, cell * .6);
    case 'M049':
      art.bigSprite(canvas, BigSprite.mongoose, at, cell * .6);
    default:
      final name = _introSprites[type];
      if (name != null) art.sprite(canvas, name, at, cell, alpha: alpha);
  }
}

/// A straight green snake facing right, head centred on [head].
void paintIntroSnake(Canvas canvas, Offset head, double cell) {
  final k = cell / _u;
  canvas.save();
  canvas.scale(k);
  final h = head / k;
  final shape = SnakeShape.of([h, h - const Offset(_u, 0)], const Offset(1, 0), id: 1);
  paintSnakeShadow(canvas, shape);
  paintSnakeBody(canvas, shape, SnakeColor.green, cellPx: cell);
  canvas.restore();
}
