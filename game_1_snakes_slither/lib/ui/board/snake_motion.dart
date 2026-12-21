// OWNER: UI agent. Path-following snake motion and burrow hop tracking.
// Spec: specs/ui/vfx-and-juice.md §3.1 & §3.2.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../contracts/view_models.dart';
import '../theme/tokens.dart';
import 'snake_painter.dart';

const _step = 0.04; // sample spacing in cells

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Offset _norm(Offset v, Offset fallback) {
  final d = v.distance;
  return d < 1e-6 ? fallback : v / d;
}

class BurrowHop {
  const BurrowHop({
    required this.entryCell,
    required this.entryArc,
    this.exitCell,
    this.exitArc,
  });

  final Cell entryCell;
  final double entryArc;
  final Cell? exitCell;
  final double? exitArc;

  bool get isHomeBurrow => exitCell == null;
}

class ActiveBurrowHop {
  const ActiveBurrowHop({
    required this.hop,
    required this.glow,
    required this.trailProgress,
    required this.ripple1,
    required this.ripple2,
    required this.emerged,
  });

  final BurrowHop hop;
  final double glow;
  final double trailProgress;
  final double ripple1;
  final double ripple2;
  final bool emerged;
}

class SnakeFrame {
  const SnakeFrame({
    required this.shape,
    required this.headScale,
    required this.darken,
    required this.splitByBurrow,
    required this.activeHops,
    this.hidden = false,
  });

  final SnakeShape shape;
  final double headScale;
  final double darken;
  final bool splitByBurrow;
  final List<ActiveBurrowHop> activeHops;
  final bool hidden;
}

/// One continuous curve for a single snake move: resting body -> rounded lane.
/// The body is a window that slides along this curve so every part passes
/// where the head went.
class SnakeMotion {
  SnakeMotion._({
    required this.rest,
    required this.snake,
    required this.lane,
    required this.pts,
    required this.cum,
    required this.bodyLen,
    required this.hops,
    required this.endHere,
    required this.totalTravel,
  });

  final SnakeShape rest;
  final Snake snake;
  final LaneTrace lane;
  final List<Offset> pts;
  final List<double> cum;
  final double bodyLen;
  final List<BurrowHop> hops;
  final bool endHere;
  final double totalTravel;

  static Duration durationFor(
    MotionKind kind,
    LaneTrace lane,
    Snake snake, {
    bool golden = false,
    bool reduced = false,
    String? lockReason,
    bool hasBurrow = false,
  }) {
    if (reduced) return const Duration(milliseconds: 150);
    return switch (kind) {
      MotionKind.exit => AppMotion.exitFor(lane.cells.length, burrow: hasBurrow, golden: golden),
      MotionKind.slide => AppMotion.exitFor(lane.cells.length, burrow: hasBurrow, golden: golden),
      MotionKind.bump => hasBurrow ? AppMotion.bonkBurrow : AppMotion.bonk,
      MotionKind.locked => lockReason != null ? const Duration(milliseconds: 600) : AppMotion.locked,
      MotionKind.action => const Duration(milliseconds: 220),
    };
  }

  /// Detects whether [lane] jumps between paired burrows or enters a Home Burrow.
  static bool laneHasBurrow(LaneTrace lane, BoardState? board) {
    for (var i = 1; i < lane.cells.length; i++) {
      final a = lane.cells[i - 1], b = lane.cells[i];
      if ((a.x - b.x).abs() + (a.y - b.y).abs() > 1) return true;
    }
    if (board != null && lane.cells.isNotEmpty) {
      final last = lane.cells.last;
      for (final o in board.obstacles) {
        if ((o.type == 'M008' || o.type == 'M020') && o.cells.contains(last)) {
          return true;
        }
      }
    }
    return false;
  }

  factory SnakeMotion.forMove(
    Snake snake,
    LaneTrace lane, {
    BoardState? board,
    bool endHere = false,
  }) {
    final rest = SnakeShape.of(
      [for (final c in snake.body) Offset((c.x + 0.5) * 10, (c.y + 0.5) * 10)],
      Offset(snake.dir.dx.toDouble(), snake.dir.dy.toDouble()),
      id: snake.id,
    );
    final dir = Offset(snake.dir.dx.toDouble(), snake.dir.dy.toDouble());

    // Build resting backbone from trailing end to leading end, in cells.
    final forwardBody = lane.fromTail ? rest.points.toList() : rest.points.reversed.toList();
    final track = <Offset>[...forwardBody];

    // Append lane cells with rounded corners, recording any burrow jumps.
    final hops = <BurrowHop>[];
    final lanePts = <Offset>[
      for (final c in lane.cells) Offset(c.x + 0.5, c.y + 0.5),
    ];

    if (lanePts.isNotEmpty) {
      // Smoothly connect leading end of resting body to first lane cell.
      final lead = track.last;
      final first = lanePts.first;
      final d0 = (first - lead).distance;
      if (d0 > _step) {
        final steps = math.max(2, (d0 / _step).round());
        for (var k = 1; k <= steps; k++) {
          track.add(Offset.lerp(lead, first, k / steps)!);
        }
      }

      for (var i = 0; i < lanePts.length - 1; i++) {
        final a = lanePts[i], b = lanePts[i + 1];
        final jump = (a - b).distance > 1.5;
        if (jump) {
          final entryArc = _arcLength(track);
          track.add(b);
          final exitArc = _arcLength(track);
          hops.add(BurrowHop(
            entryCell: lane.cells[i],
            entryArc: entryArc,
            exitCell: lane.cells[i + 1],
            exitArc: exitArc,
          ));
          continue;
        }

        // Check for a 90-degree corner at i+1 and round it.
        if (i + 2 < lanePts.length) {
          final c = lanePts[i + 2];
          final jumpNext = (b - c).distance > 1.5;
          if (!jumpNext) {
            final v1 = _norm(b - a, dir);
            final v2 = _norm(c - b, dir);
            if ((v1.dx * v2.dx + v1.dy * v2.dy).abs() < 0.2) {
              const r = 0.34;
              final pIn = b - v1 * r;
              final pOut = b + v2 * r;
              _appendLine(track, track.last, pIn);
              _appendQuad(track, pIn, b, pOut);
              continue;
            }
          }
        }
        _appendLine(track, track.last, b);
      }

      // Check if the last lane cell is a Home Burrow (M020).
      if (board != null) {
        final lastCell = lane.cells.last;
        for (final o in board.obstacles) {
          if (o.type == 'M020' && o.cells.contains(lastCell)) {
            hops.add(BurrowHop(entryCell: lastCell, entryArc: _arcLength(track)));
            break;
          }
        }
      }
    }

    // Exit direction past the last lane cell.
    final ed = lane.exitDir ?? (lane.fromTail ? null : snake.dir);
    final exitDir = ed != null
        ? Offset(ed.dx.toDouble(), ed.dy.toDouble())
        : (track.length > 1 ? _norm(track.last - track[track.length - 2], dir) : dir);

    final bodyLen = rest.length;
    if (!endHere) {
      final last = track.last;
      _appendLine(track, last, last + exitDir * (bodyLen + 4.5));
    }

    final cum = <double>[0];
    for (var i = 1; i < track.length; i++) {
      cum.add(cum.last + (track[i] - track[i - 1]).distance);
    }

    final baseTravel = cum.last - bodyLen;
    final totalTravel = endHere ? math.max(0.0, baseTravel) : math.max(0.0, cum.last - bodyLen);

    return SnakeMotion._(
      rest: rest,
      snake: snake,
      lane: lane,
      pts: track,
      cum: cum,
      bodyLen: bodyLen,
      hops: hops,
      endHere: endHere,
      totalTravel: totalTravel,
    );
  }

  static double _arcLength(List<Offset> pts) {
    var s = 0.0;
    for (var i = 1; i < pts.length; i++) {
      s += (pts[i] - pts[i - 1]).distance;
    }
    return s;
  }

  static void _appendLine(List<Offset> out, Offset a, Offset b) {
    final d = (b - a).distance;
    if (d < 1e-6) return;
    final steps = math.max(1, (d / _step).round());
    for (var k = 1; k <= steps; k++) {
      out.add(Offset.lerp(a, b, k / steps)!);
    }
  }

  static void _appendQuad(List<Offset> out, Offset p0, Offset p1, Offset p2) {
    const steps = 12;
    for (var k = 1; k <= steps; k++) {
      final t = k / steps;
      final mt = 1 - t;
      final p = p0 * (mt * mt) + p1 * (2 * mt * t) + p2 * (t * t);
      out.add(p);
    }
  }

  Offset _sampleAt(double s) {
    final clamped = s.clamp(0.0, cum.last);
    var lo = 0, hi = cum.length - 1;
    while (lo + 1 < hi) {
      final mid = (lo + hi) >> 1;
      if (cum[mid] <= clamped) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final span = math.max(1e-6, cum[hi] - cum[lo]);
    final f = (clamped - cum[lo]) / span;
    return Offset.lerp(pts[lo], pts[hi], f)!;
  }

  /// Evaluates the snake at [t] in `0..1` (or at explicit [dist] in cells).
  SnakeFrame evaluate(
    double t, {
    double? dist,
    bool sway = true,
    Duration? duration,
  }) {
    final d = (dist ?? (t.clamp(0.0, 1.0) * totalTravel)).clamp(0.0, cum.last);

    // At rest (first frame), return the exact resting SnakeShape.
    if (d <= 1e-4) {
      return SnakeFrame(
        shape: rest,
        headScale: 1.0,
        darken: 0.0,
        splitByBurrow: false,
        activeHops: _activeHops(bodyLen, duration),
      );
    }

    final leadS = bodyLen + d;
    final tailS = d;
    final samples = math.max(6, (bodyLen / _step).round());
    final raw = <Offset>[];
    for (var k = 0; k <= samples; k++) {
      final s = leadS - (k / samples) * bodyLen;
      raw.add(_sampleAt(s));
    }

    // Apply soft 0.1-cell sine sway (1 wave every 1.9 cells) when moving.
    final fallbackDir = Offset(snake.dir.dx.toDouble(), snake.dir.dy.toDouble());
    final swayed = <Offset>[];
    final moveFade = _smooth(0.0, 0.75, d) * (endHere ? (1 - _smooth(totalTravel - 0.8, totalTravel, d)) : 1.0);
    for (var k = 0; k < raw.length; k++) {
      final s = leadS - (k / samples) * bodyLen;
      var holeDamp = 1.0;
      for (final h in hops) {
        final distEntry = (s - h.entryArc).abs();
        holeDamp = math.min(holeDamp, _smooth(0.0, 0.9, distEntry));
        if (h.exitArc != null) {
          holeDamp = math.min(holeDamp, _smooth(0.0, 0.9, (s - h.exitArc!).abs()));
        }
      }
      final endDamp = endHere ? (1 - _smooth(cum.last - 1.0, cum.last, s)) : 1.0;
      final tang = _norm(
        raw[math.max(0, k - 1)] - raw[math.min(raw.length - 1, k + 1)],
        fallbackDir,
      );
      final perp = Offset(-tang.dy, tang.dx);
      final amp = sway ? 0.1 * moveFade * holeDamp * endDamp * math.sin(s * (2 * math.pi / 1.9)) : 0.0;
      swayed.add(raw[k] + perp * amp);
    }

    final ordered = lane.fromTail ? swayed.reversed.toList() : swayed;
    final tangents = <Offset>[
      for (var k = 0; k < ordered.length; k++)
        _norm(
          ordered[math.max(0, k - 1)] - ordered[math.min(ordered.length - 1, k + 1)],
          fallbackDir,
        ),
    ];

    // Head turns smoothly along the last 0.24 cell of the curve.
    final headAt = ordered.first;
    final neckBack = _sampleAt(math.max(0.0, leadS - 0.24));
    final headDir = lane.fromTail ? tangents.first : _norm(_sampleAt(leadS) - neckBack, tangents.first);

    // Burrow depth & split checks.
    var headScale = 1.0;
    var darken = 0.0;
    var split = false;
    var hidden = false;
    for (final h in hops) {
      if (tailS < h.entryArc && leadS > h.entryArc) split = true;
      if (h.isHomeBurrow) {
        if (tailS >= h.entryArc) hidden = true;
        final into = _smooth(h.entryArc - 0.9, h.entryArc + 0.2, leadS);
        if (into > 0) {
          headScale = math.min(headScale, 1.0 - 0.24 * into);
          darken = math.max(darken, 0.78 * into);
        }
      } else {
        final exitArc = h.exitArc!;
        if (leadS >= h.entryArc && leadS <= exitArc + 0.9) {
          final inHole = 1.0 - _smooth(exitArc, exitArc + 0.9, leadS);
          final enter = _smooth(h.entryArc - 0.9, h.entryArc, leadS);
          final depth = (enter * inHole).clamp(0.0, 1.0);
          headScale = math.min(headScale, 1.0 - 0.24 * depth);
          darken = math.max(darken, 0.75 * depth);
        }
      }
    }

    return SnakeFrame(
      shape: SnakeShape.fromCurve(ordered, tangents, headAt, headDir, snake.length),
      headScale: headScale,
      darken: darken,
      splitByBurrow: split,
      activeHops: _activeHops(leadS, duration, tailS: tailS),
      hidden: hidden,
    );
  }

  List<ActiveBurrowHop> _activeHops(double leadS, Duration? duration, {double tailS = 0}) {
    if (hops.isEmpty) return const [];
    final totalMs = duration?.inMilliseconds ?? 1000;
    final rippleSpan = 460.0 / math.max(1, totalMs);
    final out = <ActiveBurrowHop>[];
    for (final h in hops) {
      final glowIn = _smooth(h.entryArc - 0.9, h.entryArc - 0.1, leadS);
      final glowOut = h.isHomeBurrow
          ? (1 - _smooth(h.entryArc, h.entryArc + 0.6, tailS))
          : (1 - _smooth(h.exitArc!, h.exitArc! + 0.6, tailS));
      final glow = (glowIn * glowOut).clamp(0.0, 1.0);
      if (glow <= 0.01) continue;

      final entryProg = ((leadS - h.entryArc) / math.max(0.1, totalTravel)).clamp(0.0, 1.0);
      final r1 = leadS >= h.entryArc ? (entryProg / rippleSpan).clamp(0.0, 1.0) : 0.0;
      final emergeS = (h.exitArc ?? h.entryArc) + 0.9;
      final emerged = !h.isHomeBurrow && leadS >= emergeS;
      final exitProg = emerged ? ((leadS - emergeS) / math.max(0.1, totalTravel)).clamp(0.0, 1.0) : 0.0;
      final r2 = emerged ? (exitProg / rippleSpan).clamp(0.0, 1.0) : 0.0;
      final trail = h.isHomeBurrow
          ? 0.0
          : _smooth(h.entryArc - 0.9, emergeS, leadS);

      out.add(ActiveBurrowHop(
        hop: h,
        glow: glow,
        trailProgress: trail,
        ripple1: r1,
        ripple2: r2,
        emerged: emerged,
      ));
    }
    return out;
  }
}
