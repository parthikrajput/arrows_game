// OWNER: UI agent. Draws one board snake: a smooth S-shaped body covered with
// a scale texture, lit from the upper left, plus a head picture and tongue.
// Works in board units (one cell = 10). The points may be the resting cells
// or any position along the exit lane.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import 'board_art.dart';

const _cell = 10.0;
const _step = .04; // sample distance along the body, in cells
const _light = (x: -.5, y: -.56, z: .66);

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// The body's centre line from neck to tail tip, in cells.
class SnakeShape {
  SnakeShape._(this.points, this.tangents, this.headAt, this.dir, this.cells);

  /// Builds a [SnakeShape] directly from a pre-sampled curve in cells.
  factory SnakeShape.fromCurve(
    List<Offset> points,
    List<Offset> tangents,
    Offset headAt,
    Offset dir,
    int cells,
  ) =>
      SnakeShape._(points, tangents, headAt, dir, cells);

  factory SnakeShape.of(List<Offset> units, Offset dir, {required int id}) {
    final c = [for (final p in units) p / _cell];
    final n = c.length;
    final h = c.first;
    Offset norm(Offset v, Offset or) => v.distance < 1e-6 ? or : v / v.distance;
    final v1 = n > 1 ? norm(c[1] - h, -dir) : -dir;
    final tail = n > 1 ? norm(c[n - 1] - c[n - 2], -dir) : -dir;
    // 1 when the neck leaves the head at a right angle, 0 when straight. It
    // fades while the snake moves off, so the neck never jumps.
    final bend = n > 1 ? (1 - (v1.dx * dir.dx + v1.dy * dir.dy).abs()).clamp(0.0, 1.0) : 0.0;
    Offset at(double a, double b) => h + dir * a + v1 * b;
    final pts = <Offset>[at(.12, 0), at(-.17, 0)];
    if (bend > .05) {
      pts.addAll([
        at(-.31 * bend - .17 * (1 - bend), .10 * bend),
        at(-.33 * bend, .30),
        at(-.20 * bend, .58),
        at(-.06 * bend, .84),
      ]);
    }
    pts.addAll(c.sublist(1, math.max(1, n - 1)));
    pts.add(c.last + tail * .42);

    var q = <Offset>[];
    for (var k = 0; k < pts.length - 1; k++) {
      final m = math.max(2, ((pts[k + 1] - pts[k]).distance * 14).round());
      for (var t = 0; t < m; t++) {
        q.add(Offset.lerp(pts[k], pts[k + 1], t / m)!);
      }
    }
    q.add(pts.last);
    final raw = q;
    List<Offset> relax(List<Offset> a, int times) {
      for (var r = 0; r < times; r++) {
        a = [
          for (var k = 0; k < a.length; k++) k == 0 || k == a.length - 1 ? a[k] : (a[k] * 2 + a[k - 1] + a[k + 1]) / 4,
        ];
      }
      return a;
    }

    q = relax(q, bend > .5 ? 16 : 30);
    // The first part stays in line with the head.
    var run = 0.0;
    q = [
      for (var k = 0; k < q.length; k++)
        Offset.lerp(raw[k], q[k], _smooth(.2, .5, run += k == 0 ? 0 : (raw[k] - raw[k - 1]).distance))!,
    ];
    q = _even(relax(q, 5));

    final length = q.length * _step;
    final amp = n > 3 ? .11 : (n > 2 ? .135 : .142), freq = n > 3 ? 3.3 : (n > 2 ? 4.0 : 4.75);
    final side = id.isEven ? -1.0 : 1.0;
    final wave = <Offset>[];
    for (var k = 0; k < q.length; k++) {
      final t = norm(q[math.min(q.length - 1, k + 1)] - q[math.max(0, k - 1)], -dir);
      final s = k * _step;
      final straight = math.sin((s - .2) * freq) * _smooth(.2, .62, s);
      final bent = .75 * math.sin((s - .75) * freq) * _smooth(.75, 1.2, s);
      final a = amp * (straight * (1 - bend) + bent * bend) * (1 - .35 * _smooth(length - .4, length, s)) * side;
      wave.add(q[k] + Offset(-t.dy, t.dx) * a);
    }
    q = _even(wave);
    return SnakeShape._(
      q,
      [for (var k = 0; k < q.length; k++) norm(q[math.min(q.length - 1, k + 1)] - q[math.max(0, k - 1)], -dir)],
      h + dir * .1,
      dir,
      n,
    );
  }

  static List<Offset> _even(List<Offset> q) {
    final out = [q.first];
    var left = _step;
    for (var k = 1; k < q.length; k++) {
      final a = q[k - 1], b = q[k];
      final l = (b - a).distance;
      var t = left;
      while (t <= l) {
        out.add(Offset.lerp(a, b, t / l)!);
        t += _step;
      }
      left = t - l;
    }
    return out;
  }

  final List<Offset> points, tangents;
  final Offset headAt, dir;
  final int cells;

  double get length => (points.length - 1) * _step;

  double radius(double s) {
    final max = cells > 3 ? .178 : (cells > 2 ? .172 : .163);
    final e = math.max(0.0, length - s);
    final base = .098 + (max - .098) * _smooth(.28, .85, s);
    return base * math.pow(math.min(1.0, e / math.min(1.55, length * .62)), .72) + .006;
  }

  /// Centre of the body [f] (0 neck … 1 tail) in board units.
  Offset at(double f) => points[(f * (points.length - 1)).round().clamp(0, points.length - 1)] * _cell;

  /// Closed outline in board units, [grow] cells wider than the body.
  Path outline([double grow = 0]) {
    final a = <Offset>[], b = <Offset>[];
    for (var k = 4; k < points.length; k++) {
      final n = Offset(-tangents[k].dy, tangents[k].dx) * (radius(k * _step) + grow);
      a.add((points[k] + n) * _cell);
      b.add((points[k] - n) * _cell);
    }
    if (a.isEmpty) return Path();
    final tip = (points.last + tangents.last * .03) * _cell;
    return Path()..addPolygon([...a, tip, ...b.reversed], true);
  }
}

const _across = [-1.0, -.93, -.75, -.42, 0.0, .42, .75, .93, 1.0];

/// Scale rows of one skin picture: two repeats of the colour's pattern.
const _skinCells = {
  SnakeColor.red: 16 * .046,
  SnakeColor.green: 12 * .046,
  SnakeColor.blue: 16 * .046,
  SnakeColor.yellow: 18 * .046,
  SnakeColor.purple: 16 * .046,
  SnakeColor.orange: 16 * .046,
  SnakeColor.pink: 14 * .046,
  SnakeColor.teal: 12 * .046,
};
const _headColumn = {
  SnakeColor.red: 0,
  SnakeColor.green: 1,
  SnakeColor.blue: 2,
  SnakeColor.yellow: 3,
  SnakeColor.purple: 4,
  SnakeColor.orange: 5,
  SnakeColor.pink: 6,
  SnakeColor.teal: 7,
};

void paintSnakeShadow(Canvas canvas, SnakeShape s, {bool raised = false}) {
  final p = Paint()
    ..color = raised ? const Color(0x802A1D0A) : const Color(0x9E2A1D0A)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, raised ? .7 : .35);
  final o = raised ? const Offset(1.7, 2.1) : const Offset(.55, .7);
  canvas.drawPath(s.outline().shift(o), p);
  canvas.save();
  canvas.translate(s.headAt.dx * _cell + o.dx, s.headAt.dy * _cell + o.dy);
  canvas.rotate(math.atan2(s.dir.dy, s.dir.dx));
  canvas.drawOval(const Rect.fromLTRB(-2.6, -1.75, 3, 1.75), p);
  canvas.restore();
}

/// Body, tongue and head. [edge] is the width of the dark outline in cells.
void paintSnakeBody(
  Canvas canvas,
  SnakeShape s,
  SnakeColor color, {
  required double cellPx,
  bool head = true,
  bool tailHead = false,
  double headScale = 1.0,
  double darken = 0.0,
  double headWidthScale = 1.0,
  double headLengthScale = 1.0,
}) {
  final art = BoardArt.ready.value;
  final pal = AppColors.snakePalette(color);
  final ink = Color.lerp(pal.dark, const Color(0xFF0A0505), .35)!;
  final edge = math.max(.0105, .90 / cellPx);
  if (head) _tongue(canvas, s.headAt, s.dir);
  canvas.drawPath(s.outline(edge * .45), Paint()..color = ink);

  final n = s.points.length, m = _across.length;
  if (n > 5) {
    final rows = n - 4;
    final pos = Float32List(rows * m * 2), uv = Float32List(rows * m * 2);
    final tone = Int32List(rows * m), shine = Int32List(rows * m);
    final img = art?.skins[color];
    final w = img?.width.toDouble() ?? 1, h = img?.height.toDouble() ?? 1;
    final perCell = w / _skinCells[color]!;
    const hl = 1.8221; // |light + eye|
    var i = 0;
    for (var k = 4; k < n; k++) {
      final p = s.points[k], t = s.tangents[k], r = math.max(.002, s.radius(k * _step) - edge * .55);
      for (final v in _across) {
        pos[i * 2] = (p.dx - t.dy * v * r) * _cell;
        pos[i * 2 + 1] = (p.dy + t.dx * v * r) * _cell;
        uv[i * 2] = k * _step * perCell;
        uv[i * 2 + 1] = 1 + (v + 1) / 2 * (h - 2);
        final nx = -t.dy * v * .96, ny = t.dx * v * .96, nz = math.sqrt(math.max(0, 1 - v * v * .94));
        final df = math.max(0.0, nx * _light.x + ny * _light.y + nz * _light.z);
        final sp = math.max(0.0, (nx * _light.x + ny * _light.y + nz * (_light.z + 1)) / hl);
        final g = ((.47 + .9 * df) / 1.22).clamp(0.0, 1.0);
        final a = (math.pow(sp, 22) * .42 + math.pow(sp, 6) * .12).clamp(0.0, 1.0);
        final b = (g * 255).round();
        tone[i] = 0xFF000000 | b << 16 | b << 8 | b;
        shine[i] = (a * 255).round() << 24 | 0xFFFFFF;
        i++;
      }
    }
    final idx = Uint16List((rows - 1) * (m - 1) * 6);
    var j = 0;
    for (var k = 0; k < rows - 1; k++) {
      for (var q = 0; q < m - 1; q++) {
        final a = k * m + q, b = a + m;
        idx
          ..[j++] = a
          ..[j++] = a + 1
          ..[j++] = b
          ..[j++] = a + 1
          ..[j++] = b + 1
          ..[j++] = b;
      }
    }
    final body = ui.Vertices.raw(ui.VertexMode.triangles, pos, textureCoordinates: uv, colors: tone, indices: idx);
    final paint = Paint();
    if (img != null) {
      paint.shader = ImageShader(
        img,
        TileMode.repeated,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );
    } else {
      paint.color = pal.body;
    }
    canvas.drawVertices(body, BlendMode.modulate, paint);
    body.dispose();
    final light = ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: shine, indices: idx);
    canvas.drawVertices(light, BlendMode.dst, Paint());
    light.dispose();
  }
  if (head) {
    _head(
      canvas,
      s.headAt,
      s.dir,
      color,
      pal,
      ink,
      art,
      scale: headScale,
      widthScale: headWidthScale,
      lengthScale: headLengthScale,
      darken: darken,
    );
  }
  if (tailHead) {
    final t = s.tangents.last, at = s.points.last - t * .3;
    _tongue(canvas, at, t);
    _head(canvas, at, t, color, pal, ink, art, scale: headScale, darken: darken);
  }
}

void _tongue(Canvas canvas, Offset at, Offset d) {
  final r = Offset(-d.dy, d.dx);
  Offset p(double f, double l) => (at + d * f + r * l) * _cell;
  final a = p(.28, 0), b = p(.39, 0), c = p(.43, 0), l = p(.475, .04), m = p(.475, -.04);
  canvas.drawPath(
    Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..quadraticBezierTo(c.dx, c.dy, l.dx, l.dy)
      ..moveTo(b.dx, b.dy)
      ..quadraticBezierTo(c.dx, c.dy, m.dx, m.dy),
    Paint()
      ..color = const Color(0xFFB3202C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .2
      ..strokeCap = StrokeCap.round,
  );
}

void _head(
  Canvas canvas,
  Offset at,
  Offset dir,
  SnakeColor color,
  SnakePalette pal,
  Color ink,
  BoardArt? art, {
  double scale = 1.0,
  double widthScale = 1.0,
  double lengthScale = 1.0,
  double darken = 0.0,
}) {
  final a = math.atan2(dir.dy, dir.dx);
  canvas.save();
  canvas.translate(at.dx * _cell, at.dy * _cell);
  if (scale != 1.0) canvas.scale(scale);
  if (widthScale != 1.0 || lengthScale != 1.0) {
    canvas.rotate(a);
    canvas.scale(lengthScale, widthScale);
    canvas.rotate(-a);
  }
  final bodyColor = darken > 0 ? Color.lerp(pal.body, const Color(0xFF1F1A17), darken)! : pal.body;
  if (art == null) {
    canvas.rotate(a);
    const oval = Rect.fromLTRB(-2.6, -1.75, 3.1, 1.75);
    canvas.drawOval(oval, Paint()..color = bodyColor);
    canvas.drawOval(
      oval,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = .2,
    );
  } else {
    // Four lit pictures (right, down, left, up); only the rest is rotated.
    final turn = (a / (math.pi / 2)).round();
    canvas.rotate(a - turn * math.pi / 2);
    const side = 128.0;
    final p = Paint()..filterQuality = FilterQuality.medium;
    if (darken > 0) {
      p.colorFilter = ColorFilter.mode(
        const Color(0xFF1F1A17).withValues(alpha: darken.clamp(0.0, 0.85)),
        BlendMode.srcATop,
      );
    }
    canvas.drawImageRect(
      art.heads,
      Rect.fromLTWH(_headColumn[color]! * side, turn % 4 * side, side, side),
      Rect.fromCenter(center: Offset.zero, width: side / 150 * _cell, height: side / 150 * _cell),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
  canvas.restore();
}
