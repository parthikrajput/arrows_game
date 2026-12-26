// OWNER: UI agent. Draws one board snake: a smooth S-shaped body covered with
// a scale texture, lit from the upper left, plus a head picture and tongue.
// Works in board units (one cell = 10). The points may be the resting cells
// or any position along the exit lane.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import 'board_art.dart';

const _cell = 10.0;
const _step = SnakeShape.step;
const _light = (x: -.5, y: -.56, z: .66);

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// The body's centre line from neck to tail tip, in cells.
class SnakeShape {
  SnakeShape._(
    this.points,
    this.tangents,
    this.headAt,
    this.dir,
    this.cells, {
    double? total,
    this.skip = 0,
    this.tail = true,
    this.head = true,
    this.headScale = const Size(1, 1),
    this.headClip,
  }) : length = total ?? (points.length - 1) * step;

  /// Sample distance along the body, in cells.
  static const step = .04;

  /// A part of a moving body. [points] run from neck to tail; [skip] cells of
  /// the body before them and, without [tail], some after them are not seen.
  factory SnakeShape.window(
    List<Offset> points, {
    required Offset headAt,
    required Offset dir,
    required int cells,
    required double skip,
    required double total,
    required bool tail,
    required bool head,
    required Size scale,
    Path? headClip,
  }) => SnakeShape._(
    points,
    _tangentsOf(points, -dir),
    headAt,
    dir,
    cells,
    total: total,
    skip: skip,
    tail: tail,
    head: head,
    headScale: scale,
    headClip: headClip,
  );

  SnakeShape withHead({required Size scale}) => SnakeShape._(
    points,
    tangents,
    headAt,
    dir,
    cells,
    total: length,
    skip: skip,
    tail: tail,
    head: head,
    headScale: scale,
    headClip: headClip,
  );

  /// The same snake with its body on other points.
  SnakeShape moved(List<Offset> to, {Offset? dir, Offset? headAt}) => SnakeShape._(
    to,
    _tangentsOf(to, -this.dir),
    headAt ?? this.headAt + to.first - points.first,
    dir ?? this.dir,
    cells,
    total: length,
    skip: skip,
    tail: tail,
    head: head,
    headScale: headScale,
    headClip: headClip,
  );

  static List<Offset> _tangentsOf(List<Offset> q, Offset or) => [
    for (var k = 0; k < q.length; k++)
      () {
        final v = q[math.min(q.length - 1, k + 1)] - q[math.max(0, k - 1)];
        return v.distance < 1e-6 ? or : v / v.distance;
      }(),
  ];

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
    q = even(relax(q, 5));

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
    q = even(wave);
    return SnakeShape._(
      q,
      [for (var k = 0; k < q.length; k++) norm(q[math.min(q.length - 1, k + 1)] - q[math.max(0, k - 1)], -dir)],
      h + dir * .1,
      dir,
      n,
    );
  }

  static List<Offset> even(List<Offset> q) {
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

  /// Length of the whole body, also when only a part is seen.
  final double length;

  /// Cells of the body before the first point.
  final double skip;

  /// The tail tip, and the head, belong to this part.
  final bool tail, head;

  /// Size of the head along and across the body.
  final Size headScale;

  /// The head is only seen inside this (a burrow rim), in board units.
  final Path? headClip;

  /// All of the snake is seen.
  bool get whole => head && tail && skip == 0 && headClip == null;

  /// The first samples lie under the head picture.
  int get _first => skip == 0 && head ? 4 : 0;

  double _arc(int k) => skip + k * step;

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
    for (var k = _first; k < points.length; k++) {
      final n = Offset(-tangents[k].dy, tangents[k].dx) * (radius(_arc(k)) + grow);
      a.add((points[k] + n) * _cell);
      b.add((points[k] - n) * _cell);
    }
    if (a.isEmpty) return Path();
    final tip = (points.last + tangents.last * .03) * _cell;
    return Path()..addPolygon([...a, if (tail) tip, ...b.reversed], true);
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

/// Soft contact shadow. [lift] 0 = lying on the stone, 1 = well above it.
/// Drawn as see-through triangles that fade out to the sides. A real blur
/// costs the graphics chip several extra passes for each snake in every
/// frame, which made full boards too slow while a snake slides.
void paintSnakeShadow(Canvas canvas, SnakeShape s, {double lift = 0}) {
  final color = Color.lerp(const Color(0x9E2A1D0A), const Color(0x802A1D0A), lift)!;
  final soft = .35 + .35 * lift;
  canvas.save();
  canvas.translate(.55 + 1.15 * lift, .7 + 1.4 * lift);
  _bodyShadow(canvas, s, color, soft);
  if (s.head && s.headClip == null) _headShadow(canvas, s, color, soft);
  canvas.restore();
}

/// How far the soft edge reaches, in units of its softness.
const _fade = 2.4;

/// Share of the shadow [d] away from the edge of a wide shape (inside < 0).
double _edge(double d, double soft) {
  // Logistic curve: within 1% of a Gaussian blur's edge.
  return 1 / (1 + math.exp(1.702 * d / soft));
}

int _alpha(Color c, double share) => (c.a * 255 * share.clamp(0.0, 1.0)).round() << 24 | (c.toARGB32() & 0xFFFFFF);

void _shadowMesh(Canvas canvas, Float32List pos, Int32List tone, int rows, int columns) {
  final idx = Uint16List((rows - 1) * (columns - 1) * 6);
  var j = 0;
  for (var k = 0; k < rows - 1; k++) {
    for (var q = 0; q < columns - 1; q++) {
      final a = k * columns + q, b = a + columns;
      idx
        ..[j++] = a
        ..[j++] = a + 1
        ..[j++] = b
        ..[j++] = a + 1
        ..[j++] = b + 1
        ..[j++] = b;
    }
  }
  final mesh = ui.Vertices.raw(ui.VertexMode.triangles, pos, colors: tone, indices: idx);
  canvas.drawVertices(mesh, BlendMode.dst, Paint());
  mesh.dispose();
}

const _shadowAcross = [-1.0, -.86, -.72, -.58, -.44, -.28, 0.0, .28, .44, .58, .72, .86, 1.0];

/// How far the way turns within [reach] samples of [k], signed, in radians.
double _turn(List<Offset> tangents, int k, int reach) {
  final a = tangents[math.max(0, k - reach)], b = tangents[math.min(tangents.length - 1, k + reach)];
  return math.atan2(a.dx * b.dy - a.dy * b.dx, a.dx * b.dx + a.dy * b.dy);
}

void _bodyShadow(Canvas canvas, SnakeShape s, Color color, double soft) {
  final from = s._first, n = s.points.length - from, m = _shadowAcross.length;
  if (n < 2) return;
  // A little rounder than the body: in a sharp bend the inner side would lie
  // over itself and look darker.
  final mid = [
    for (var k = 0; k < n; k++)
      () {
        final w = math.min(4, math.min(k, n - 1 - k));
        var sum = Offset.zero;
        for (var j = k - w; j <= k + w; j++) {
          sum += s.points[from + j];
        }
        return sum * (_cell / (2 * w + 1));
      }(),
  ];
  final along = SnakeShape._tangentsOf(mid, -s.dir);
  // The shadow goes softly past both ends. In between every second sample is
  // enough for something this soft.
  final over = [
    for (final f in const [_fade, 1.4, .7]) f * soft,
  ];
  final at = <(int, double)>[
    for (final o in over) (0, -o),
    for (var k = 0; k < n - 1; k += k < 6 || n - k < 8 ? 1 : 2) (k, 0),
    (n - 1, 0),
    for (final o in over.reversed) (n - 1, o),
  ];
  final pos = Float32List(at.length * m * 2);
  final tone = Int32List(at.length * m);
  var i = 0;
  for (final (k, past) in at) {
    final t = along[k], p = mid[k] + t * past, r = s.radius(s._arc(from + k)) * _cell;
    double inside(int samples, double out) => out >= _fade * soft ? 0 : _edge(out - samples * _step * _cell, soft);
    final end = math.min(inside(k, -past), inside(n - 1 - k, past));
    final reach = r + _fade * soft;
    // The inner side of a bend stops at the bend's middle.
    final bend = _turn(along, k, 3) / (6 * _step * _cell);
    final most = bend.abs() < 1e-3 ? double.infinity : .95 / bend.abs();
    for (final v in _shadowAcross) {
      final d = v * bend > 0 ? math.min(v.abs() * reach, most) * v.sign : v * reach;
      pos[i * 2] = p.dx - t.dy * d;
      pos[i * 2 + 1] = p.dy + t.dx * d;
      tone[i++] = d.abs() == reach ? 0 : _alpha(color, (_edge(d - r, soft) - _edge(d + r, soft)) * end);
    }
  }
  _shadowMesh(canvas, pos, tone, at.length, m);
}

const _headRings = [-_fade, -1.5, -.8, -.3, .3, .8, 1.5, _fade];

void _headShadow(Canvas canvas, SnakeShape s, Color color, double soft) {
  const around = 28, long = 2.8, wide = 1.75;
  final m = _headRings.length + 1;
  final pos = Float32List((around + 1) * m * 2);
  final tone = Int32List((around + 1) * m);
  // The oval's middle lies a little in front of the head's.
  final c = s.headAt * _cell + s.dir * .2, d = s.dir;
  var i = 0;
  for (var k = 0; k <= around; k++) {
    final a = k * 2 * math.pi / around, x = math.cos(a), y = math.sin(a);
    void add(double grow, double share) {
      final f = x * math.max(0, long + grow), w = y * math.max(0, wide + grow);
      pos[i * 2] = c.dx + d.dx * f - d.dy * w;
      pos[i * 2 + 1] = c.dy + d.dy * f + d.dx * w;
      tone[i++] = _alpha(color, share);
    }

    add(-long, 1);
    for (final ring in _headRings) {
      add(ring * soft, ring == _fade ? 0 : _edge(ring * soft, soft));
    }
  }
  _shadowMesh(canvas, pos, tone, around + 1, m);
}

/// Body, tongue and head. A thin edge in a darker
/// shade of the skin keeps the snake clear of the stone.
void paintSnakeBody(
  Canvas canvas,
  SnakeShape s,
  SnakeColor color, {
  required double cellPx,
  bool head = true,
  bool tailHead = false,
}) {
  final art = BoardArt.ready.value;
  final pal = AppColors.snakePalette(color);
  final ink = Color.lerp(pal.dark, const Color(0xFF0A0505), .18)!;
  final edge = math.max(.011, .85 / cellPx);
  head = head && s.head;
  final clip = s.headClip;
  void headLayer(void Function() draw) {
    canvas.save();
    if (clip != null) canvas.clipPath(clip);
    final at = s.headAt * _cell, a = math.atan2(s.dir.dy, s.dir.dx);
    canvas
      ..translate(at.dx, at.dy)
      ..rotate(a)
      ..scale(s.headScale.width, s.headScale.height)
      ..rotate(-a)
      ..translate(-at.dx, -at.dy);
    draw();
    canvas.restore();
  }

  if (head) headLayer(() => _tongue(canvas, s.headAt, s.dir));
  canvas.drawPath(s.outline(edge * .45), Paint()..color = ink);

  final n = s.points.length, m = _across.length, from = s._first;
  if (n > from + 1) {
    final rows = n - from;
    final pos = Float32List(rows * m * 2), uv = Float32List(rows * m * 2);
    final tone = Int32List(rows * m), shine = Int32List(rows * m);
    final img = art?.skins[color];
    final w = img?.width.toDouble() ?? 1, h = img?.height.toDouble() ?? 1;
    final perCell = w / _skinCells[color]!;
    const hl = 1.8221; // |light + eye|
    var i = 0;
    for (var k = from; k < n; k++) {
      final p = s.points[k], t = s.tangents[k], r = math.max(.002, s.radius(s._arc(k)) - edge * .55);
      for (final v in _across) {
        pos[i * 2] = (p.dx - t.dy * v * r) * _cell;
        pos[i * 2 + 1] = (p.dy + t.dx * v * r) * _cell;
        uv[i * 2] = s._arc(k) * perCell;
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
  if (head) headLayer(() => _head(canvas, s.headAt, s.dir, color, pal, ink, art));
  if (tailHead && s.tail) {
    final t = s.tangents.last, at = s.points.last - t * .3;
    _tongue(canvas, at, t);
    _head(canvas, at, t, color, pal, ink, art);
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

void _head(Canvas canvas, Offset at, Offset dir, SnakeColor color, SnakePalette pal, Color ink, BoardArt? art) {
  final a = math.atan2(dir.dy, dir.dx);
  canvas.save();
  canvas.translate(at.dx * _cell, at.dy * _cell);
  if (art == null) {
    canvas.rotate(a);
    const oval = Rect.fromLTRB(-2.6, -1.75, 3.1, 1.75);
    canvas.drawOval(oval, Paint()..color = pal.body);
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
    canvas.drawImageRect(
      art.heads,
      Rect.fromLTWH(_headColumn[color]! * side, turn % 4 * side, side, side),
      Rect.fromCenter(center: Offset.zero, width: side / 150 * _cell, height: side / 150 * _cell),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
  canvas.restore();
}
