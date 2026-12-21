// OWNER: UI agent. The stone board: frame, floor, snakes, obstacles and the
// board helpers (preview, hint, hammer). Look: design/moss_stone/. Keeps the
// contract:
//  - constructor (data, geometry, onMotionDone),
//  - cells drawn via the geometry (one board unit = cell / 10, so cell x
//    spans x*10 .. x*10+10 exactly like geometry.rectOf),
//  - onMotionDone(motion.id) called exactly once per motion.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../contracts/view_models.dart';
import '../../features/gameplay/board_geometry.dart';
import '../theme/tokens.dart';
import '../l10n.dart';
import 'board_art.dart';
import 'mechanic_art.dart';
import 'snake_motion.dart';
import 'snake_painter.dart';

/// Gold-orange light around the frame: hard levels and Golden Slither Rush.
class BoardGlow extends InheritedWidget {
  const BoardGlow({super.key, required this.on, required super.child});
  final bool on;
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<BoardGlow>()?.on ?? false;
  @override
  bool updateShouldNotify(BoardGlow old) => old.on != on;
}

class BoardCanvas extends StatefulWidget {
  const BoardCanvas({
    super.key,
    required this.data,
    required this.geometry,
    required this.onMotionDone,
    this.golden = false,
  });

  final BoardViewData data;
  final BoardGeometry geometry;
  final void Function(int motionId) onMotionDone;

  /// Warm stone and glow of Golden Slither Rush.
  final bool golden;

  @override
  State<BoardCanvas> createState() => _BoardCanvasState();
}

class _BoardCanvasState extends State<BoardCanvas> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);

  /// Slow loop for the hint glow, firefly and hammer shimmer.
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  int? _playing;
  Map<int, SnakeMotion> _motions = const {};
  final Set<int> _emergeHaptic = {};

  bool get _reduced => widget.data.reducedMotion || AppMotion.reduced(context);

  @override
  void initState() {
    super.initState();
    BoardArt.load();
    _c.addListener(_checkBurrowHaptic);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  void _checkBurrowHaptic() {
    if (_reduced || _motions.isEmpty) return;
    final m = widget.data.motion;
    if (m == null || m.id != _playing) return;
    final primary = _motions[m.snake.id];
    if (primary == null) return;
    final frame = primary.evaluate(_c.value, sway: false, duration: _c.duration);
    for (var i = 0; i < frame.activeHops.length; i++) {
      if (frame.activeHops[i].emerged && _emergeHaptic.add(i)) {
        HapticFeedback.lightImpact();
      }
    }
  }

  @override
  void didUpdateWidget(BoardCanvas old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final d = widget.data;
    final wantIdle =
        !_reduced && (d.hintSnakeId != null || d.hintObstacleId != null || d.hammerMode || d.guideSnakeId != null);
    if (wantIdle && !_idle.isAnimating) _idle.repeat();
    if (!wantIdle && _idle.isAnimating) _idle.stop();

    final m = d.motion;
    if (m == null || m.id == _playing) return;
    _playing = m.id;
    _emergeHaptic.clear();
    final hasBurrow = SnakeMotion.laneHasBurrow(m.lane, d.board) ||
        m.others.any((o) => SnakeMotion.laneHasBurrow(o.lane, d.board));
    _c.duration = SnakeMotion.durationFor(
      m.kind,
      m.lane,
      m.snake,
      golden: widget.golden,
      reduced: _reduced,
      lockReason: m.lockReason,
      hasBurrow: hasBurrow,
    );
    _motions = {
      if (m.snake.id >= 0 && (m.kind == MotionKind.exit || m.kind == MotionKind.slide || m.kind == MotionKind.bump))
        m.snake.id: SnakeMotion.forMove(
          m.snake,
          m.lane,
          board: d.board,
          endHere: m.kind == MotionKind.slide,
        ),
      for (final o in m.others)
        if (m.kind == MotionKind.exit || m.kind == MotionKind.slide || m.kind == MotionKind.bump)
          o.snake.id: SnakeMotion.forMove(
            o.snake,
            o.lane,
            board: d.board,
            endHere: m.kind == MotionKind.slide,
          ),
    };
    _c.forward(from: 0).whenComplete(() {
      if (mounted && _playing == m.id) widget.onMotionDone(m.id);
    });
  }

  @override
  void dispose() {
    _c.removeListener(_checkBurrowHaptic);
    _c.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = BoardGlow.of(context);
    return Semantics(
      label: context.l10n.boardLabel(widget.data.board.snakes.length),
      child: AnimatedBuilder(
        animation: Listenable.merge([_c, _idle, BoardArt.ready]),
        builder: (_, _) => CustomPaint(
          size: widget.geometry.size,
          painter: BoardPainter(
            widget.data,
            widget.geometry,
            _c.value,
            _idle.value,
            art: BoardArt.ready.value,
            golden: widget.golden,
            glow: glow,
            motions: _motions,
            motionDuration: _c.duration,
            reduced: _reduced,
          ),
        ),
      ),
    );
  }
}

const _u = 10.0; // board units per cell

/// Pictures of the parts of the board that don't move between Moves. Each
/// is recorded once and replayed every frame, so an animating frame only
/// paints what moves (and blurs are never recomputed per frame).
class _StaticLayers {
  static String? _bgKey;
  static ui.Picture? _bg;
  static Object? _restKey;
  static ui.Picture? _rest;

  static ui.Picture background(String key, void Function(Canvas) paint) {
    if (_bgKey == key && _bg != null) return _bg!;
    _bg?.dispose();
    _bgKey = key;
    return _bg = _record(paint);
  }

  static ui.Picture resting(Object key, void Function(Canvas) paint) {
    if (_restKey == key && _rest != null) return _rest!;
    _rest?.dispose();
    _restKey = key;
    return _rest = _record(paint);
  }

  static ui.Picture _record(void Function(Canvas) paint) {
    final rec = ui.PictureRecorder();
    paint(Canvas(rec));
    return rec.endRecording();
  }
}

/// Identity of the resting layer: rebuilt when the board, the set of moving
/// snakes or a display option changes.
class _RestKey {
  _RestKey(this.board, this.moving, this.colourBlind, this.cell, this.art);
  final BoardState board;
  final Set<int> moving;
  final bool colourBlind;
  final double cell;
  final BoardArt? art;
  @override
  bool operator ==(Object o) =>
      o is _RestKey &&
      identical(o.board, board) &&
      o.colourBlind == colourBlind &&
      o.cell == cell &&
      identical(o.art, art) &&
      o.moving.length == moving.length &&
      o.moving.containsAll(moving);
  @override
  int get hashCode => Object.hash(identityHashCode(board), colourBlind, cell, moving.length);
}

class BoardPainter extends CustomPainter {
  BoardPainter(
    this.d,
    this.g,
    this.t,
    this.idle, {
    this.art,
    this.golden = false,
    this.glow = false,
    this.motions = const {},
    this.motionDuration,
    this.reduced = false,
  });
  final BoardViewData d;
  final BoardGeometry g;
  final double t;
  final double idle;
  final BoardArt? art;
  final bool golden;
  final bool glow;
  final Map<int, SnakeMotion> motions;
  final Duration? motionDuration;
  final bool reduced;

  int get cols => g.columns;
  int get rows => g.rows;

  @override
  void paint(Canvas canvas, Size size) {
    final k = g.cell / _u;
    canvas.save();
    canvas.scale(k);
    // The frame sits in the 16 dp gutter, so it never pushes cells around.
    final m = math.min(4.2, 14 / k);
    canvas.drawPicture(
      _StaticLayers.background('$cols x $rows @ $m ${art != null} $golden $glow', (c) => _ground(c, m)),
    );
    if (d.hammerMode) {
      canvas.drawRect(_floorRect(), Paint()..color = const Color(0x66352C1A));
    }
    final motion = d.motion;
    final pulse = motion?.kind == MotionKind.action ? math.sin(t * math.pi) : 0.0;
    final moving = motion?.snakeIds.toSet() ?? const <int>{};
    // Glows (Hint, Hammer, tutorial) and pulses animate every frame, so
    // those boards are painted live; every other board replays one picture.
    final live = d.hammerMode || d.hintSnakeId != null || d.hintObstacleId != null || pulse > 0;
    void resting(Canvas c) {
      for (final o in d.board.obstacles) {
        _obstacle(c, o, top: false, pulse: motion?.obstacle?.id == o.id ? pulse : 0);
      }
      for (final r in d.board.rocks.values) {
        _rock(c, r.cell);
      }
      c.save();
      c.clipRect(_floorRect().inflate(m));
      // Ground layer first, Canopy (layer 1) on top.
      for (final layer in [0, 1]) {
        final here = [
          for (final s in d.board.snakes.values)
            if (s.marks.layer == layer && !moving.contains(s.id) && !s.marks.hidden) (s, _shape(_restPose(s), s)),
        ];
        // Ice and shadows first, so no shadow falls on another snake.
        for (final (s, shape) in here) {
          paintSnakeGround(c, s);
          if (!s.marks.ghost) paintSnakeShadow(c, shape, raised: layer == 1);
        }
        for (final (s, shape) in here) {
          _drawSnake(c, shape, s);
        }
      }
      c.restore();
    }

    if (live) {
      resting(canvas);
    } else {
      canvas.drawPicture(_StaticLayers.resting(_RestKey(d.board, moving, d.colourBlind, g.cell, art), resting));
    }
    canvas.save();
    canvas.clipRect(_floorRect().inflate(m));
    final activeHops = <ActiveBurrowHop>[];
    if (motion != null) {
      final totalMs = motionDuration?.inMilliseconds ?? 500;
      final elapsedMs = t * totalMs;
      final swell = (!reduced && elapsedMs < 170) ? math.sin((elapsedMs / 170) * math.pi) : 0.0;
      for (final (s, lane) in [
        if (motion.snake.id >= 0) (motion.snake, motion.lane),
        for (final o in motion.others) (o.snake, o.lane),
      ]) {
        final sm = motions[s.id];
        if (sm != null) {
          final curveT = switch (motion.kind) {
            MotionKind.exit => const Cubic(0.4, 0.0, 0.2, 1.0).transform(t),
            MotionKind.slide => const Cubic(0.4, 0.0, 0.2, 1.0).transform(t),
            MotionKind.bump => t < 0.55
                ? Curves.easeOut.transform(t / 0.55)
                : 1 - Curves.easeIn.transform((t - 0.55) / 0.45),
            _ => t,
          };
          final frame = sm.evaluate(curveT, sway: !reduced, duration: motionDuration);
          activeHops.addAll(frame.activeHops);
          if (!frame.hidden) {
            paintSnakeShadow(canvas, frame.shape, raised: true);
            _drawSnake(
              canvas,
              frame.shape,
              s,
              headScale: frame.headScale,
              darken: frame.darken,
              headWidthScale: 1 + 0.13 * swell,
              headLengthScale: 1 - 0.09 * swell,
              hideMarks: frame.splitByBurrow,
            );
          }
        } else {
          final shape = _shape(_motionPose(motion, s, lane), s);
          paintSnakeShadow(canvas, shape, raised: true);
          _drawSnake(canvas, shape, s);
        }
      }
    }
    canvas.restore();
    for (final o in d.board.obstacles) {
      _obstacle(canvas, o, top: true, pulse: 0);
    }
    if (activeHops.isNotEmpty) {
      _paintBurrowHops(canvas, activeHops);
    }
    if (d.board.night) {
      _night(canvas);
      // Counts stay bright above the dark cover.
      for (final s in d.board.snakes.values) {
        if (!moving.contains(s.id) && !s.marks.hidden) paintSnakeMarks(canvas, s, _shape(_restPose(s), s));
      }
    }
    if (motion != null && motion.kind == MotionKind.bump) {
      final flash = t < .5 ? t * 2 : (1 - t) * 2;
      for (final l in [motion.lane, for (final o in motion.others) o.lane]) {
        if (l.blocker != null) _cross(canvas, _c(l.blocker!), flash);
      }
    }
    if (motion != null && motion.kind == MotionKind.locked && motion.snake.id >= 0) {
      final a = t < .15 ? t / .15 : (t > .85 ? (1 - t) / .15 : 1.0);
      paintLockIcon(canvas, _c(motion.snake.head) + const Offset(0, -6.5), motion.lockReason, a.clamp(0, 1));
    }
    final pv = d.preview;
    if (pv != null) {
      final s = d.board.snakes[pv.snakeId];
      if (s != null) _lane(canvas, s, pv.lane);
    }
    final guide = d.guideSnakeId == null || motion != null ? null : d.board.snakes[d.guideSnakeId];
    if (guide != null) _hand(canvas, _c(guide.body[guide.body.length ~/ 2]));
    canvas.restore();
  }

  /// Tutorial hand tapping the guided snake.
  void _hand(Canvas canvas, Offset at) {
    final press = (math.sin(idle * 2 * math.pi) + 1) / 2;
    canvas.drawCircle(at, 3 + press * 3, Paint()..color = Colors.white.withValues(alpha: .55 * (1 - press)));
    final tip = at + Offset(1.2, 1.2 + press * 1.4);
    final palm = Paint()..color = const Color(0xFFFFE0C2);
    final edge = _stroke(const Color(0xFF8D5524), .45);
    final finger = RRect.fromRectAndRadius(Rect.fromLTWH(tip.dx - 1.1, tip.dy, 2.2, 5.6), const Radius.circular(1.1));
    final hand = RRect.fromRectAndRadius(Rect.fromLTWH(tip.dx - 1.6, tip.dy + 4, 5.6, 5), const Radius.circular(1.8));
    canvas.drawRRect(hand, palm);
    canvas.drawRRect(hand, edge);
    canvas.drawRRect(finger, palm);
    canvas.drawRRect(finger, edge);
  }

  void _obstacle(Canvas canvas, Obstacle o, {required bool top, required double pulse}) {
    if (pulse > 0) {
      for (final c in o.cells) {
        canvas.drawCircle(_c(c), 5 + pulse * 1.5, Paint()..color = Colors.white.withValues(alpha: .5 * pulse));
      }
    }
    paintObstacle(canvas, o, top: top, idle: idle, hammerMode: d.hammerMode, hint: d.hintObstacleId == o.id);
  }

  /// Jungle Night: dark cover over the floor with light around the last moved
  /// snake and the preview lane.
  void _night(Canvas canvas) {
    final floor = _floorRect();
    final lit = <Offset>[];
    final s = d.litSnakeId == null ? null : d.board.snakes[d.litSnakeId];
    if (s != null) lit.addAll(s.body.map(_c));
    final pv = d.preview;
    if (pv != null) lit.addAll(pv.lane.cells.map(_c));
    final m = d.motion;
    if (m != null && m.snake.id >= 0) lit.addAll(m.snake.body.map(_c));
    canvas.saveLayer(floor.inflate(2), Paint());
    canvas.drawRect(floor, Paint()..color = d.brightNights ? const Color(0x99222A28) : const Color(0xC7222A28));
    for (final p in lit) {
      final r = Rect.fromCircle(center: p, radius: 24);
      canvas.drawCircle(
        p,
        24,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = const RadialGradient(
            colors: [Color(0xF2000000), Color(0x00000000)],
            stops: [.45, 1],
          ).createShader(r),
      );
    }
    canvas.restore();
  }

  SnakeShape _shape(_Pose pose, Snake s) => SnakeShape.of(pose.points, pose.dir, id: s.id);

  void _drawSnake(
    Canvas canvas,
    SnakeShape shape,
    Snake s, {
    double headScale = 1.0,
    double darken = 0.0,
    double headWidthScale = 1.0,
    double headLengthScale = 1.0,
    bool hideMarks = false,
  }) {
    final m = s.marks;
    final see = m.ghost ? .5 : (m.layer == 0 && m.lock == 'M032' ? .6 : 1.0);
    if (see < 1) canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: see));
    if (d.hammerMode || d.hintSnakeId == s.id) {
      final pulse = .7 + .3 * math.sin(idle * 2 * math.pi);
      canvas.drawPath(
        shape.outline(.12),
        Paint()
          ..color = AppColors.hintGlow.withValues(alpha: pulse)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, d.hammerMode ? .9 : 1.8),
      );
      canvas.drawCircle(
        shape.headAt * _u,
        3,
        Paint()
          ..color = AppColors.hintGlow.withValues(alpha: pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
      );
    }
    if (m.wideSide != null) {
      final side = Offset(m.wideSide!.dx.toDouble(), m.wideSide!.dy.toDouble()) * _u;
      canvas.save();
      canvas.translate(side.dx, side.dy);
      paintSnakeBody(canvas, shape, s.color, cellPx: g.cell, head: false);
      canvas.restore();
    }
    paintSnakeBody(
      canvas,
      shape,
      s.color,
      cellPx: g.cell,
      tailHead: m.hydra,
      headScale: headScale,
      darken: darken,
      headWidthScale: headWidthScale,
      headLengthScale: headLengthScale,
    );
    if (!hideMarks) {
      paintSnakeWraps(canvas, s, shape);
      paintSnakeMarks(canvas, s, shape, colourBlind: d.colourBlind);
    }
    if (see < 1) canvas.restore();
    if (d.hintSnakeId == s.id) {
      _firefly(canvas, shape.headAt * _u + Offset(3.5, 5.6 - 1.2 * math.sin(idle * 2 * math.pi)));
    }
  }

  // ── geometry helpers ──
  Offset _c(Cell c) => Offset(c.x * _u + _u / 2, c.y * _u + _u / 2);
  Rect _floorRect() => Rect.fromLTRB(0, 0, cols * _u, rows * _u);

  // ── frame and floor ──

  /// Stone tiles with moss in the joints and the frame with gold corners. The
  /// floor picture has 11 × 11 cells; smaller boards show its top left part.
  void _ground(Canvas canvas, double m) {
    final floor = _floorRect(), outer = floor.inflate(m);
    final r = Radius.circular(m * .8);
    if (glow) {
      for (final (grow, blur, color) in const [(1.2, 5.0, Color(0x66EC9628)), (.5, 2.2, Color(0xBFF0A032))]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(outer.inflate(grow), r),
          Paint()
            ..color = color
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
        );
      }
      canvas.drawRRect(RRect.fromRectAndRadius(outer.inflate(.4), r), Paint()..color = AppColors.hardGlow);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer.shift(const Offset(0, 1.6)), r),
      Paint()
        ..color = const Color(0x5C544420)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );
    final a = art;
    if (a == null) {
      canvas.drawRRect(RRect.fromRectAndRadius(outer, r), Paint()..color = const Color(0xFFD9D0BA));
      canvas.drawRect(floor, Paint()..color = AppColors.tileJoint);
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < cols; x++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x * _u + .4, y * _u + .4, 9.2, 9.2), const Radius.circular(.7)),
            Paint()..color = golden ? AppColors.rushTile : AppColors.tile,
          );
        }
      }
      return;
    }
    final cell = a.floor.width / 11;
    final p = Paint()..filterQuality = FilterQuality.medium;
    if (golden) p.colorFilter = const ColorFilter.mode(Color(0xFFFFE9B4), BlendMode.modulate);
    for (var y = 0; y < rows; y += 11) {
      for (var x = 0; x < cols; x += 11) {
        final w = math.min(11, cols - x), h = math.min(11, rows - y);
        canvas.drawImageRect(
          a.floor,
          Rect.fromLTWH(0, 0, w * cell, h * cell),
          Rect.fromLTWH(x * _u, y * _u, w * _u, h * _u),
          p,
        );
      }
    }
    // The frame stands higher than the floor: soft shade along its inner edge.
    for (final (rect, from, to) in [
      (Rect.fromLTWH(0, 0, floor.width, 1.1), Alignment.topCenter, Alignment.bottomCenter),
      (Rect.fromLTWH(0, 0, 1.1, floor.height), Alignment.centerLeft, Alignment.centerRight),
    ]) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: from,
            end: to,
            colors: const [Color(0x80342A16), Color(0x00342A16)],
          ).createShader(rect),
      );
    }
    a.paintFrame(canvas, floor, m);
  }

  void _rock(Canvas canvas, Cell cell) {
    final at = _c(cell);
    if (d.hammerMode) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 10, height: 10), const Radius.circular(1.2)),
        Paint()
          ..color = AppColors.hintGlow.withValues(alpha: .75 + .25 * math.sin(idle * 2 * math.pi))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
      );
    }
    final a = art;
    if (a != null) {
      a.sprite(canvas, 'rock', at, _u);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 9.2, height: 9.2), const Radius.circular(.8)),
        Paint()..color = AppColors.blockStone,
      );
    }
  }

  // ── snakes ──

  /// Points from head to tail plus the head direction.
  _Pose _restPose(Snake s) => _Pose(s.body.map(_c).toList(), Offset(s.dir.dx.toDouble(), s.dir.dy.toDouble()));

  _Pose _motionPose(Motion m, Snake s, LaneTrace lane) {
    final dir = Offset(s.dir.dx.toDouble(), s.dir.dy.toDouble());
    switch (m.kind) {
      case MotionKind.locked || MotionKind.action:
        final wob = m.kind == MotionKind.locked ? math.sin(t * math.pi * 4) * .9 * (1 - t) : 0.0;
        final pose = _restPose(s);
        return _Pose([for (final p in pose.points) p + Offset(wob, 0)], dir);
      case MotionKind.exit:
        final travel = (lane.cells.length + s.length + 1) * _u;
        return _slide(s, lane, Curves.easeIn.transform(t) * travel);
      case MotionKind.slide:
        return _slide(s, lane, Curves.easeInOut.transform(t) * lane.cells.length * _u, endHere: true);
      case MotionKind.bump:
        final reach = lane.cells.isEmpty ? .25 * _u : lane.cells.length * _u + .2 * _u;
        final there = t < .55 ? Curves.easeOut.transform(t / .55) : 1 - Curves.easeIn.transform((t - .55) / .45);
        return _slide(s, lane, reach * there);
    }
  }

  /// The snake slithers [dist] units along its own body, then along the
  /// lane (which may bend or jump through burrows), then straight on, so
  /// the tail follows every bend the head took. A tail-first lane runs the
  /// track the other way round.
  _Pose _slide(Snake s, LaneTrace lane, double dist, {bool endHere = false}) {
    final fwd = s.body.map(_c).toList(); // head first
    final body = lane.fromTail ? fwd.reversed.toList() : fwd; // leading end first
    final track = <Offset>[...body.reversed];
    for (final c in lane.cells) {
      track.add(_c(c));
    }
    final last = track.last;
    final sd = Offset(s.dir.dx.toDouble(), s.dir.dy.toDouble());
    final ed = lane.exitDir ?? (lane.fromTail ? null : s.dir);
    Offset dir;
    if (ed != null) {
      dir = Offset(ed.dx.toDouble(), ed.dy.toDouble());
    } else {
      final v = track.length > 1 ? track.last - track[track.length - 2] : sd;
      dir = v.distance < 1e-6 ? sd : v / v.distance;
    }
    if (!endHere) {
      for (var i = 1; i <= s.length + 40; i++) {
        track.add(last + dir * (i * _u));
      }
    }
    final cum = <double>[0];
    for (var i = 1; i < track.length; i++) {
      cum.add(cum.last + (track[i] - track[i - 1]).distance);
    }
    Offset at(double a) {
      a = a.clamp(0, cum.last);
      var i = 1;
      while (i < cum.length - 1 && cum[i] < a) {
        i++;
      }
      final f = (a - cum[i - 1]) / math.max(1e-6, cum[i] - cum[i - 1]);
      return Offset.lerp(track[i - 1], track[i], f)!;
    }

    final len = (s.length - 1) * _u;
    final pts = <Offset>[];
    for (var k = 0; k < s.length; k++) {
      pts.add(at(dist + len - k * _u)); // leading end first
    }
    final ordered = lane.fromTail ? pts.reversed.toList() : pts; // head first again
    final h = ordered.length > 1 ? (ordered[0] - ordered[1]) : dir;
    final hd = h.distance < 1e-6 ? sd : h / h.distance;
    return _Pose(ordered, hd);
  }

  Paint _stroke(Color c, double w, {bool round = true}) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
    ..strokeJoin = StrokeJoin.round;

  void _firefly(Canvas canvas, Offset c) {
    canvas.drawCircle(
      c,
      4.2,
      Paint()
        ..color = const Color(0xE6FFF59D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.7),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c + const Offset(-.4, -1.4), width: 3.2, height: 1.8),
      Paint()..color = const Color(0xD9FFFFFF),
    );
    canvas.drawCircle(c, 1.3, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(c, 1.3, _stroke(const Color(0xFFB8860B), .35));
  }

  Path _dashed(Path src, List<double> pattern) {
    final out = Path();
    for (final m in src.computeMetrics()) {
      var d = 0.0;
      var on = true;
      var i = 0;
      while (d < m.length) {
        final len = pattern[i % pattern.length];
        if (on) out.addPath(m.extractPath(d, math.min(d + math.max(len, .01), m.length)), Offset.zero);
        d += len;
        on = !on;
        i++;
      }
    }
    return out;
  }

  // ── preview lane (Tongue-Flick Preview) ──
  void _lane(Canvas canvas, Snake s, LaneTrace lane) {
    final startCell = lane.fromTail ? s.body.last : s.head;
    final h = _c(startCell);
    Offset dir;
    if (lane.fromTail && s.body.length > 1) {
      final v = _c(s.body.last) - _c(s.body[s.body.length - 2]);
      dir = v / v.distance;
    } else {
      dir = Offset(s.dir.dx.toDouble(), s.dir.dy.toDouble());
    }
    final blocked = lane.blocker != null;
    final col = lane.unknown
        ? AppColors.sageTextTop
        : blocked
        ? AppColors.previewBlocked
        : AppColors.previewClear;
    // Polyline through every lane cell; a burrow jump starts a new piece.
    final pts = <Offset>[h + dir * 7.6, for (final c in lane.cells) _c(c)];
    if (blocked) {
      final bc = _c(lane.blocker!);
      final from = pts.length > 1 ? pts.last : h;
      final v = bc - from;
      pts.add(v.distance < 1e-6 ? bc : bc - v / v.distance * 3.4);
    } else if (!lane.unknown) {
      final ed = lane.exitDir;
      final out = ed == null ? dir : Offset(ed.dx.toDouble(), ed.dy.toDouble());
      pts.add((pts.length > 1 ? pts.last : h) + out * 3);
    }
    if (pts.length > 1) {
      final line = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        if ((pts[i] - pts[i - 1]).distance > _u * 1.6) {
          line.moveTo(pts[i].dx, pts[i].dy);
        } else {
          line.lineTo(pts[i].dx, pts[i].dy);
        }
      }
      canvas.drawPath(_dashed(line, const [.1, 2.3]), _stroke(const Color(0xE6FFFFFF), 2));
      canvas.drawPath(_dashed(line, const [.1, 2.3]), _stroke(col, 1.25));
    }
    final t0 = h + dir * 4.6, t1 = h + dir * 6.4;
    final perp = Offset(-dir.dy, dir.dx);
    canvas.drawPath(
      Path()
        ..moveTo(t0.dx, t0.dy)
        ..lineTo(t1.dx, t1.dy)
        ..relativeLineTo(dir.dx * 1.1 + perp.dx * .9, dir.dy * 1.1 + perp.dy * .9)
        ..moveTo(t1.dx, t1.dy)
        ..relativeLineTo(dir.dx * 1.1 - perp.dx * .9, dir.dy * 1.1 - perp.dy * .9),
      _stroke(const Color(0xFFD81B3C), .75),
    );
    if (blocked) _cross(canvas, _c(lane.blocker!), 1);
    if (lane.unknown) {
      final end = pts.last;
      canvas.drawCircle(end, 2.6, Paint()..color = Colors.white);
      canvas.drawCircle(end, 2.6, _stroke(AppColors.sageTextTop, .6));
      final tp = TextPainter(
        text: const TextSpan(
          text: '?',
          style: TextStyle(
            fontFamily: AppText.uiFont,
            fontSize: 3.6,
            color: AppColors.sageTextTop,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, end - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _cross(Canvas canvas, Offset c, double a) {
    if (a <= 0) return;
    canvas.drawCircle(c, 3.2, Paint()..color = Colors.white.withValues(alpha: a));
    canvas.drawCircle(c, 3.2, _stroke(AppColors.previewBlocked.withValues(alpha: a), .8));
    final x = _stroke(AppColors.previewBlocked.withValues(alpha: a), 1.1);
    canvas.drawLine(c + const Offset(-1.4, -1.4), c + const Offset(1.4, 1.4), x);
    canvas.drawLine(c + const Offset(1.4, -1.4), c + const Offset(-1.4, 1.4), x);
  }

  static const _burrowPairColors = [
    Color(0xFFFFC65A), // gold
    Color(0xFF63E6CF), // teal
    Color(0xFFFF8C86), // ruby
  ];

  Color _burrowColor(Cell c) {
    for (final o in d.board.obstacles) {
      if ((o.type == 'M008' || o.type == 'M044') && o.cells.contains(c)) {
        return _burrowPairColors[o.id % _burrowPairColors.length];
      }
    }
    return _burrowPairColors.first;
  }

  void _paintBurrowHops(Canvas canvas, List<ActiveBurrowHop> hops) {
    for (final ah in hops) {
      final col = _burrowColor(ah.hop.entryCell);
      final p1 = _c(ah.hop.entryCell);
      // Glowing ring on entry hole.
      canvas.drawCircle(
        p1,
        4.1,
        _stroke(col.withValues(alpha: 0.85 * ah.glow), 0.9),
      );
      if (ah.ripple1 > 0 && ah.ripple1 < 1) {
        final r = 4.0 + ah.ripple1 * 4.5;
        canvas.drawCircle(p1, r, _stroke(col.withValues(alpha: (1 - ah.ripple1) * 0.8), 0.7));
      }
      final exit = ah.hop.exitCell;
      if (exit != null) {
        final p2 = _c(exit);
        canvas.drawCircle(
          p2,
          4.1,
          _stroke(col.withValues(alpha: 0.85 * ah.glow), 0.9),
        );
        if (ah.ripple2 > 0 && ah.ripple2 < 1) {
          final r = 4.0 + ah.ripple2 * 4.5;
          canvas.drawCircle(p2, r, _stroke(col.withValues(alpha: (1 - ah.ripple2) * 0.8), 0.7));
        }
        // S-curve light trail between paired holes.
        if (!reduced && ah.trailProgress > 0) {
          final mid = (p1 + p2) / 2;
          final perp = Offset(-(p2.dy - p1.dy), p2.dx - p1.dx) * 0.16;
          final trail = Path()
            ..moveTo(p1.dx, p1.dy)
            ..cubicTo(mid.dx + perp.dx, mid.dy + perp.dy, mid.dx - perp.dx, mid.dy - perp.dy, p2.dx, p2.dy);
          canvas.drawPath(
            trail,
            _stroke(col.withValues(alpha: 0.55 * ah.glow), 0.75),
          );
          for (final m in trail.computeMetrics()) {
            for (final offset in [0.0, 0.25, 0.5]) {
              final f = ((ah.trailProgress + offset) % 1.0).clamp(0.0, 1.0);
              final pos = m.getTangentForOffset(m.length * f)?.position;
              if (pos != null) {
                canvas.drawCircle(pos, 0.95, Paint()..color = col.withValues(alpha: 0.9 * ah.glow));
              }
            }
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(BoardPainter o) =>
      o.t != t ||
      o.idle != idle ||
      o.d != d ||
      o.g.cell != g.cell ||
      !identical(o.art, art) ||
      o.golden != golden ||
      o.glow != glow ||
      o.reduced != reduced;
}

class _Pose {
  const _Pose(this.points, this.dir);

  /// Head first.
  final List<Offset> points;
  final Offset dir;
}
