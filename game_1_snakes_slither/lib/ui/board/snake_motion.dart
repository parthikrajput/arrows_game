// OWNER: UI agent. How a snake moves. The whole way of one move is laid out
// once as a curve: the resting body, then the lane with rounded bends and a
// gentle side-to-side sway. The body is a window that slides along this curve,
// so every part passes exactly where the head went. A burrow cuts the curve
// in two: the snake sinks into the first hole and rises out of its twin.
// Arc lengths are in cells, pictures in board units (one cell = 10).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../contracts/view_models.dart';
import 'snake_painter.dart';

const _unit = 10.0;
const _step = SnakeShape.step;

/// Way under the ground between two holes, in cells.
const _under = .9;

/// How far the head is still drawn while it sinks or rises, in cells.
const _sink = .34;

/// Dark opening and gold ring of a burrow picture, in cells.
const holeOpening = .272;
const holeRing = .3;

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Offset _cellAt(Cell c) => Offset(c.x + .5, c.y + .5);
Offset _dirOf(Dir d) => Offset(d.dx.toDouble(), d.dy.toDouble());
Offset _norm(Offset v, Offset or) => v.distance < 1e-6 ? or : v / v.distance;

/// One end of a leg inside a hole. [way] is the direction of travel there.
class _Hole {
  const _Hole(this.at, this.way);
  final Offset at, way;
}

/// A piece of the way above the ground, sampled every [_step] cells.
class _Leg {
  _Leg(this.start, this.points, {this.from, this.into});
  final double start;
  final List<Offset> points;
  final _Hole? from, into;

  double get end => start + (points.length - 1) * _step;

  /// Point at [arc]; before and after the leg it goes straight on.
  Offset at(double arc) {
    final f = (arc - start) / _step;
    final last = points.length - 1;
    if (f <= 0) return points.first + _norm(points[0] - points[1], Offset.zero) * (-f * _step);
    if (f >= last) return points.last + _norm(points[last] - points[last - 1], Offset.zero) * ((f - last) * _step);
    final i = f.floor();
    return Offset.lerp(points[i], points[i + 1], f - i)!;
  }
}

/// A visible part of the moving snake and the hole edges it passes.
class SnakePiece {
  const SnakePiece(this.shape, this.shades);
  final SnakeShape shape;
  final List<HoleShade> shades;
}

/// Darkness over the part of the body that is already deep in the hole.
class HoleShade {
  const HoleShade(this.at, this.way, this.strength, {required this.entering});
  final Offset at, way;
  final double strength;
  final bool entering;
}

/// Light on a linked pair of holes at one moment.
class HoleGlow {
  const HoleGlow({
    required this.from,
    required this.to,
    required this.tone,
    required this.ring,
    required this.reach,
    required this.fromRipple,
    required this.toRipple,
  });
  final Offset from, to;

  /// 0 gold, 1 teal, 2 ruby: the ring colour of the pair.
  final int tone;

  /// Strength of rings and trail, how far the trail has run, and the age of
  /// the two ripples (1 = over). All 0..1.
  final double ring, reach, fromRipple, toRipple;
}

class _Link {
  _Link(this.from, this.to, this.tone, this.enter, this.leave);
  final Offset from, to;
  final int tone;

  /// Arc lengths: the first hole, and the twin.
  final double enter, leave;
  double enterT = 2, leaveT = 2;
}

class SnakeMotion {
  SnakeMotion._(this.kind, this.snake, this.lane, this._rest, this._legs, this._links, this._lead, this.distance);

  factory SnakeMotion(MotionKind kind, Snake s, LaneTrace lane, BoardState board, {bool calm = false}) {
    final rest = SnakeShape.of([for (final c in s.body) _cellAt(c) * _unit], _dirOf(s.dir), id: s.id);
    if (kind == MotionKind.locked || kind == MotionKind.action) {
      return SnakeMotion._(kind, s, lane, rest, const [], const [], 0, 0);
    }
    final fromTail = lane.fromTail;
    // Trailing end first, as the arc grows in the direction of travel.
    final track = fromTail ? [...rest.points] : rest.points.reversed.toList();
    final lead = (track.length - 1) * _step;
    final first = fromTail ? s.body.last : s.head;
    final out = fromTail ? _norm(track.last - track[math.max(0, track.length - 8)], -_dirOf(s.dir)) : _dirOf(s.dir);

    // Split the lane at holes.
    final runs = <List<Offset>>[[]];
    final pairs = <(Offset, Offset, int)>[];
    for (var i = 0; i < lane.cells.length; i++) {
      final here = lane.cells[i];
      runs.last.add(_cellAt(here));
      if (i + 1 == lane.cells.length) break;
      final next = lane.cells[i + 1];
      final hole = board.obstacles
          .where((o) => (o.type == 'M008' || o.type == 'M044') && o.cells.contains(here) && o.cells.contains(next))
          .firstOrNull;
      // Coming out of a twin and walking into the next cell is no jump back.
      if (hole != null && here != next && runs.last.length > (runs.length > 1 ? 1 : 0)) {
        pairs.add((_cellAt(here), _cellAt(next), hole.id % 3));
        runs.add([]);
      }
    }
    final home =
        kind == MotionKind.exit &&
        lane.cells.isNotEmpty &&
        board.obstacles.any((o) => o.type == 'M020' && o.cells.contains(lane.cells.last));

    // The end of the way: on out of the board, or towards the blocker.
    Offset endWay(List<Offset> run, Offset before) {
      if (lane.blocker != null && run.isNotEmpty) {
        final v = _cellAt(lane.blocker!) - run.last;
        if (v.distance > .1 && v.distance < 1.5) return v / v.distance;
      }
      if (lane.exitDir != null) return _dirOf(lane.exitDir!);
      return run.length > 1 ? _norm(run.last - run[run.length - 2], before) : before;
    }

    final legs = <_Leg>[];
    final links = <_Link>[];
    var start = 0.0;
    var stop = lead; // arc where the leading end is above the last cell
    final nose = fromTail ? .42 : .12;
    var beyond = 0.0; // cells a jump skips before the edge of the board
    for (var i = 0; i < runs.length; i++) {
      final run = runs[i];
      final last = i == runs.length - 1;
      final into = !last || home;
      final raw = <Offset>[];
      if (i == 0) {
        raw.add(track.last);
        // The lane starts at the first cell in front of the snake.
        raw.addAll(run);
      } else {
        raw.addAll(run);
      }
      final way = endWay(run, i == 0 ? (_norm(_cellAt(first) - track[math.max(0, track.length - 30)], out)) : out);
      final straight = run.isEmpty ? out : way;
      if (!into && kind == MotionKind.exit) {
        final p = raw.last;
        final edge = straight.dx.abs() > .5
            ? (straight.dx > 0 ? board.width - p.dx : p.dx)
            : (straight.dy > 0 ? board.height - p.dy : p.dy);
        beyond = math.max(0, edge - .5);
      }
      if (!into) raw.add(raw.last + straight * (kind == MotionKind.exit ? lead + beyond + 3 : 1.2));
      var line = _even(_round(_even(raw)));
      if (line.length < 3) line = [line.first, line.first + straight * _step, line.first + straight * _step * 2];

      // Where the leading end would stand on the last cell.
      var mark = 0;
      if (run.isNotEmpty) {
        var best = double.infinity;
        for (var k = 0; k < line.length; k++) {
          final d2 = (line[k] - run.last).distanceSquared;
          if (d2 < best) {
            best = d2;
            mark = k;
          }
        }
      }
      if (!calm) {
        final from = i == 0 ? 0.0 : .1;
        final stopAt = into ? (line.length - 1) * _step : (kind == MotionKind.exit ? 1e9 : mark * _step + nose);
        line = _even(_sway(line, from, stopAt, s.id.isEven ? -1.0 : 1.0));
        mark = math.min(mark, line.length - 1);
      }
      final points = i == 0 ? [...track, ...line.skip(1)] : line;
      final leg = _Leg(
        start,
        points,
        from: i == 0 ? null : _Hole(run.first, _norm(points[math.min(5, points.length - 1)] - points.first, way)),
        into: into ? _Hole(run.last, _norm(points.last - points[math.max(0, points.length - 6)], way)) : null,
      );
      legs.add(leg);
      stop = start + (i == 0 ? lead : 0) + mark * _step + (run.isEmpty ? 0 : nose);
      if (!last) links.add(_Link(pairs[i].$1, pairs[i].$2, pairs[i].$3, leg.end, leg.end + _under));
      start = leg.end + _under;
    }
    final goal = switch (kind) {
      MotionKind.exit => home ? legs.last.end + lead + _sink : stop + beyond + lead + 1,
      MotionKind.slide => stop,
      _ => lane.cells.isEmpty ? lead + .25 : stop + .2,
    };
    final m = SnakeMotion._(kind, s, lane, rest, legs, links, lead, math.max(0, goal - lead));
    for (final l in links) {
      l
        ..enterT = m._timeAt(l.enter - lead)
        ..leaveT = m._timeAt(l.leave - lead);
    }
    return m;
  }

  final MotionKind kind;
  final Snake snake;
  final LaneTrace lane;
  final SnakeShape _rest;
  final List<_Leg> _legs;
  final List<_Link> _links;

  /// Arc of the leading end before the move (= length of the body).
  final double _lead;

  /// Cells the snake travels.
  final double distance;

  bool get usesHole => _links.isNotEmpty;

  /// When the leading end comes out of each twin, 0..1 of the move.
  Iterable<double> get arrivals => _links.map((l) => l.leaveT);

  /// Time a move takes when the player watches it.
  Duration get duration => Duration(
    milliseconds: switch (kind) {
      MotionKind.exit || MotionKind.slide =>
        usesHole ? (480 + distance * 70).round().clamp(900, 1400) : (300 + distance * 38).round().clamp(380, 720),
      MotionKind.bump => usesHole ? 800 : 380,
      MotionKind.locked => 200,
      MotionKind.action => 220,
    },
  );

  static const _go = Cubic(.42, .04, .8, .78);

  double _progress(double t) => switch (kind) {
    MotionKind.exit => _go.transform(t),
    MotionKind.slide => Curves.easeInOut.transform(t),
    MotionKind.bump =>
      t < .55 ? Curves.easeOut.transform(t / .55) : 1 - Curves.easeInOut.transform(((t - .55) / .45).clamp(0, 1)),
    _ => 0,
  };

  double _timeAt(double d) {
    var a = 0.0, b = kind == MotionKind.bump ? .55 : 1.0;
    if (d > distance) return 2;
    for (var i = 0; i < 24; i++) {
      final m = (a + b) / 2;
      if (_progress(m) * distance < d) {
        a = m;
      } else {
        b = m;
      }
    }
    return b;
  }

  /// The visible parts at [t] (0..1); [ms] is the time since the tap.
  List<SnakePiece> pieces(double t, double ms) {
    // The head swells a little when it is tapped.
    final k = ms < 170 ? math.sin(ms / 170 * math.pi) : 0.0;
    final squash = Size(1 - .09 * k, 1 + .13 * k);
    if (_legs.isEmpty) {
      return [SnakePiece((kind == MotionKind.locked ? _shake(t) : _rest).withHead(scale: squash), const [])];
    }
    final moved = _progress(t) * distance;
    final head = _lead + moved, tail = moved;
    final out = <SnakePiece>[];
    for (final leg in _legs) {
      final hi = math.min(head, leg.end), lo = math.max(tail, leg.start);
      // The head end leads, except for a snake that goes tail first.
      final headArc = lane.fromTail ? tail : head;
      final headHere = headArc > leg.start - _sink && headArc < leg.end + _sink;
      if (hi - lo < _step && !headHere) continue;
      var pts = <Offset>[];
      for (var a = hi; a > lo; a -= _step) {
        pts.add(leg.at(a));
      }
      pts.add(leg.at(lo));
      if (pts.length < 3) pts = [leg.at(hi), leg.at(hi - .01), leg.at(hi - .02)];
      var skip = head - hi;
      if (lane.fromTail) {
        pts = pts.reversed.toList();
        skip = lo - tail;
      }
      final side = lane.fromTail ? 1.0 : -1.0;
      var look = _norm(leg.at(headArc) - leg.at(headArc + side * .24), _dirOf(snake.dir));
      if (moved < .3) look = _norm(Offset.lerp(_rest.dir, look, moved / .3)!, look);

      // Sinking or rising: smaller with depth, and cut by the rim.
      var depth = 0.0;
      _Hole? hole;
      var entering = true;
      if (leg.into != null && headArc > leg.end - .3) {
        hole = leg.into;
        depth = _smooth(leg.end - .3, leg.end + _sink, headArc);
      } else if (leg.from != null && headArc < leg.start + .3) {
        hole = leg.from;
        entering = false;
        depth = 1 - _smooth(leg.start - _sink, leg.start + .3, headArc);
      }
      final size = 1 - .24 * depth;
      var shape = SnakeShape.window(
        pts,
        headAt: leg.at(headArc + side * .02),
        dir: look,
        cells: _rest.cells,
        skip: skip,
        total: _rest.length,
        tail: lane.fromTail ? hi >= head - 1e-6 : lo <= tail + 1e-6,
        scale: Size(squash.width * size, squash.height * size),
        head: headHere,
        headClip: hole == null ? null : _rim(hole, entering: entering),
      );
      if (_legs.length == 1) shape = _settle(shape, t);

      out.add(
        SnakePiece(shape, [
          if (leg.into != null && hi > leg.end - .4)
            HoleShade(
              leg.into!.at,
              leg.into!.way,
              _smooth(leg.end - .3, leg.end, head) * (1 - _smooth(leg.end - .1, leg.end + .1, tail)),
              entering: true,
            ),
          if (leg.from != null && lo < leg.start + .4)
            HoleShade(
              leg.from!.at,
              leg.from!.way,
              _smooth(leg.start - .4, leg.start - .32, head) * (1 - _smooth(leg.start, leg.start + .3, tail)),
              entering: false,
            ),
        ]),
      );
    }
    return out;
  }

  /// Light of the linked holes at [t]; [length] is the move in ms.
  Iterable<HoleGlow> glows(double t, double length) sync* {
    final moved = _progress(t) * distance, head = _lead + moved;
    for (final l in _links) {
      final ring = _smooth(l.enter - .9, l.enter - .1, head) * (1 - _smooth(l.enter - .2, l.leave + .5, moved));
      final a = (t - l.enterT) * length / 460, b = (t - l.leaveT) * length / 460;
      if (ring <= 0 && (a < 0 || a >= 1) && (b < 0 || b >= 1)) continue;
      yield HoleGlow(
        from: l.from,
        to: l.to,
        tone: l.tone,
        ring: ring,
        reach: _smooth(l.enter - .25, l.leave, head),
        fromRipple: a < 0 || a > 1 ? 1 : a,
        toRipple: b < 0 || b > 1 ? 1 : b,
      );
    }
  }

  /// What the head may cover: the hole itself and the side it comes from.
  static Path _rim(_Hole h, {required bool entering}) {
    final c = h.at * _unit, f = entering ? -h.way : h.way, r = Offset(-f.dy, f.dx);
    Offset p(double a, double b) => c + (f * a + r * b) * _unit;
    return Path()
      ..fillType = PathFillType.nonZero
      ..addPolygon([p(0, -2), p(2, -2), p(2, 2), p(0, 2)], true)
      ..addOval(Rect.fromCircle(center: c, radius: holeOpening * _unit));
  }

  /// A locked snake shivers along its body and stays where it is.
  SnakeShape _shake(double t) {
    final p = _rest.points;
    return _rest.moved([
      for (var i = 0; i < p.length; i++)
        p[i] +
            Offset(-_rest.tangents[i].dy, _rest.tangents[i].dx) *
                (.075 * math.sin(t * math.pi * 4 - i * _step * 3) * (1 - t) * _smooth(0, .12, t)),
    ]);
  }

  /// A snake that stops on new cells ends in its resting curve.
  SnakeShape _settle(SnakeShape s, double t) {
    if (kind != MotionKind.slide || lane.fromTail || t < .6) return s;
    final cells = [...snake.body.reversed, ...lane.cells];
    final end = cells.sublist(math.max(0, cells.length - snake.length)).reversed.map(_cellAt).toList();
    if (end.length < 2) return s;
    final way = lane.exitDir != null ? _dirOf(lane.exitDir!) : _norm(end[0] - end[1], s.dir);
    final goal = SnakeShape.of([for (final p in end) p * _unit], way, id: snake.id);
    final f = _smooth(.6, 1, t);
    final n = s.points.length - 1, g = goal.points.length - 1;
    return s.moved(
      [for (var i = 0; i <= n; i++) Offset.lerp(s.points[i], goal.points[(i * g / n).round()], f)!],
      dir: _norm(Offset.lerp(s.dir, goal.dir, f)!, goal.dir),
      headAt: Offset.lerp(s.headAt, goal.headAt, f),
    );
  }

  // ── curve helpers ──

  static List<Offset> _even(List<Offset> q) => SnakeShape.even(q);

  /// Rounds the corners; both ends stay.
  static List<Offset> _round(List<Offset> a) {
    for (var r = 0; r < 70; r++) {
      a = [
        for (var k = 0; k < a.length; k++) k == 0 || k == a.length - 1 ? a[k] : (a[k] * 2 + a[k - 1] + a[k + 1]) / 4,
      ];
    }
    return a;
  }

  /// Side-to-side sway of the way itself. It grows softly after [from] and
  /// is gone at [stop], so holes and cell centres are met in the middle.
  static List<Offset> _sway(List<Offset> q, double from, double stop, double side) => [
    for (var k = 0; k < q.length; k++)
      () {
        final s = k * _step;
        final t = _norm(q[math.min(q.length - 1, k + 1)] - q[math.max(0, k - 1)], Offset.zero);
        final a = .1 * side * math.sin(s * 2 * math.pi / 1.9) * _smooth(from, from + .8, s) * _smooth(0, .8, stop - s);
        return q[k] + Offset(-t.dy, t.dx) * a;
      }(),
  ];
}
