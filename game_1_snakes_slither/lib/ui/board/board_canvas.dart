// OWNER: UI agent. The stone board: frame, floor, snakes, obstacles and the
// board helpers (preview, hint, hammer). Look: design/moss_stone/. Keeps the
// contract:
//  - constructor (data, geometry, onMotionDone),
//  - cells drawn via the geometry (one board unit = cell / 10, so cell x
//    spans x*10 .. x*10+10 exactly like geometry.rectOf),
//  - onMotionDone(motion.id) called exactly once per motion, trailing ones
//    included. Every motion runs on its own clock, so quick taps overlap.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../contracts/ui_feedback.dart';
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

/// One motion on screen with its own clock.
class _Run {
  _Run(this.motion, this.plans, this.clock);
  final Motion motion;

  /// The way of every moving snake, worked out once for each move.
  final List<SnakeMotion> plans;
  final AnimationController clock;

  /// Moments (0..1) when a snake comes out of a hole; each gives one tick.
  List<double> ticks = const [];

  MotionFrame get frame =>
      MotionFrame(motion, clock.value, plans: plans, length: clock.duration!.inMilliseconds.toDouble());
}

class _BoardCanvasState extends State<BoardCanvas> with TickerProviderStateMixin {

  /// Slow loop for the hint glow, firefly and hammer shimmer.
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  /// Running motions by id, oldest first.
  final Map<int, _Run> _runs = {};

  bool get _reduced => widget.data.reducedMotion || AppMotion.reduced(context);

  @override
  void initState() {
    super.initState();
    BoardArt.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BoardCanvas old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _tick(_Run run) {
    if (run.ticks.isEmpty || run.clock.value < run.ticks.first) return;
    run.ticks = run.ticks.sublist(1);
    UiFeedback.of(context).haptic();
  }

  void _sync() {
    final d = widget.data;
    final wantIdle =
        !_reduced && (d.hintSnakeId != null || d.hintObstacleId != null || d.hammerMode || d.guideSnakeId != null);
    if (wantIdle && !_idle.isAnimating) _idle.repeat();
    if (!wantIdle && _idle.isAnimating) _idle.stop();

    final shown = [...d.trailing, ?d.motion];
    _runs.removeWhere((id, run) {
      if (shown.any((m) => m.id == id)) return false;
      run.clock.dispose();
      return true;
    });
    for (final m in shown) {
      if (!_runs.containsKey(m.id)) _start(m);
    }
  }

  void _start(Motion m) {
    final plans = [
      for (final (s, lane) in [if (m.snake.id >= 0) (m.snake, m.lane), for (final o in m.others) (o.snake, o.lane)])
        SnakeMotion(m.kind, s, lane, m.board ?? widget.data.board, calm: _reduced),
    ];
    final longest = plans.fold(Duration.zero, (a, p) => p.duration > a ? p.duration : a);
    var length = _reduced
        ? const Duration(milliseconds: 150)
        : switch (m.kind) {
            // The Rush round runs against the clock, so moves stay quick.
            MotionKind.exit when widget.golden => AppMotion.exitFor(m.lane.cells.length + m.snake.length),
            _ when plans.isNotEmpty => longest,
            _ => const Duration(milliseconds: 220),
          };
    // The lock-reason icon stays up for 600 ms.
    if (m.kind == MotionKind.locked && m.lockReason != null && !_reduced) {
      length = const Duration(milliseconds: 600);
    }
    final run = _Run(m, plans, AnimationController(vsync: this, duration: length));
    run.ticks = _reduced ? const [] : ([for (final p in plans) ...p.arrivals.where((t) => t < 1)]..sort());
    _runs[m.id] = run;
    run.clock.addListener(() => _tick(run));
    run.clock.forward().whenComplete(() {
      if (mounted && identical(_runs[m.id], run)) widget.onMotionDone(m.id);
    });
  }

  @override
  void dispose() {
    for (final run in _runs.values) {
      run.clock.dispose();
    }
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = BoardGlow.of(context);
    final current = _runs[widget.data.motion?.id];
    final trailing = [
      for (final run in _runs.values)
        if (!identical(run, current)) run,
    ];
    return Semantics(
      label: context.l10n.boardLabel(widget.data.board.snakes.length),
      child: AnimatedBuilder(
        animation: Listenable.merge([for (final run in _runs.values) run.clock, _idle, BoardArt.ready]),
        builder: (_, _) => CustomPaint(
          size: widget.geometry.size,
          painter: BoardPainter(
            widget.data,
            widget.geometry,
            current?.clock.value ?? 0,
            _idle.value,
            plans: current?.plans ?? const [],
            length: current?.frame.length ?? 0,
            trailing: [for (final run in trailing) run.frame],
            calm: _reduced,
            art: BoardArt.ready.value,
            golden: widget.golden,
            glow: glow,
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

/// One motion at one moment: [t] is 0..1 of its [length] in ms.
class MotionFrame {
  const MotionFrame(this.motion, this.t, {required this.plans, required this.length});
  final Motion motion;
  final double t;
  final List<SnakeMotion> plans;
  final double length;
}

class BoardPainter extends CustomPainter {
  BoardPainter(
    this.d,
    this.g,
    this.t,
    this.idle, {
    this.plans = const [],
    this.length = 0,
    this.trailing = const [],
    this.calm = false,
    this.art,
    this.golden = false,
    this.glow = false,
  });
  final BoardViewData d;
  final BoardGeometry g;
  final double t;
  final double idle;

  /// The way of every moving snake, and the length of the move in ms.
  final List<SnakeMotion> plans;
  final double length;

  /// Earlier moves that still finish.
  final List<MotionFrame> trailing;

  /// Less motion: no light on holes.
  final bool calm;
  final BoardArt? art;
  final bool golden;
  final bool glow;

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
    final runs = [...trailing, if (motion != null) MotionFrame(motion, t, plans: plans, length: length)];
    final pulses = {
      for (final r in runs)
        if (r.motion.kind == MotionKind.action && r.motion.obstacle != null)
          r.motion.obstacle!.id: math.sin(r.t * math.pi),
    };
    // Snakes already gone from the board need no place in the resting layer.
    final moving = {
      for (final r in runs)
        for (final id in r.motion.snakeIds)
          if (d.board.snakes.containsKey(id)) id,
    };
    // Glows (Hint, Hammer, tutorial) and pulses animate every frame, so
    // those boards are painted live; every other board replays one picture.
    final live = d.hammerMode || d.hintSnakeId != null || d.hintObstacleId != null || pulses.isNotEmpty;
    void resting(Canvas c) {
      for (final o in d.board.obstacles) {
        _obstacle(c, o, top: false, pulse: pulses[o.id] ?? 0);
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
          if (!s.marks.ghost) paintSnakeShadow(c, shape, lift: layer.toDouble());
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
    for (final r in runs) {
      final ms = r.t * r.length;
      if (!calm) {
        for (final p in r.plans) {
          for (final h in p.glows(r.t, r.length)) {
            _holeGlow(canvas, h, r.t * r.length);
          }
        }
      }
      // The tapped snake lifts a little off the stone while it moves.
      final lift = .3 * math.min(1.0, ms / 90);
      for (final p in r.plans) {
        for (final piece in p.pieces(r.t, calm ? 1e6 : ms)) {
          paintSnakeShadow(canvas, piece.shape, lift: lift);
          _drawSnake(canvas, piece.shape, p.snake);
          for (final h in piece.shades) {
            _holeShade(canvas, h);
          }
        }
      }
    }
    canvas.restore();
    for (final o in d.board.obstacles) {
      _obstacle(canvas, o, top: true, pulse: 0);
    }
    if (d.board.night) {
      _night(canvas);
      // Counts stay bright above the dark cover.
      for (final s in d.board.snakes.values) {
        if (!moving.contains(s.id) && !s.marks.hidden) paintSnakeMarks(canvas, s, _shape(_restPose(s), s));
      }
    }
    for (final MotionFrame(motion: m, :t) in runs) {
      if (m.kind == MotionKind.bump) {
        final flash = t < .5 ? t * 2 : (1 - t) * 2;
        for (final l in [m.lane, for (final o in m.others) o.lane]) {
          if (l.blocker != null) _cross(canvas, _c(l.blocker!), flash);
        }
      }
      if (m.kind == MotionKind.locked && m.snake.id >= 0) {
        final a = t < .15 ? t / .15 : (t > .85 ? (1 - t) / .15 : 1.0);
        paintLockIcon(canvas, _c(m.snake.head) + const Offset(0, -6.5), m.lockReason, a.clamp(0, 1));
      }
    }
    final pv = d.preview;
    if (pv != null) {
      final s = d.board.snakes[pv.snakeId];
      if (s != null) _lane(canvas, s, pv.lane);
    }
    final guide = d.guideSnakeId == null || runs.isNotEmpty ? null : d.board.snakes[d.guideSnakeId];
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
    for (final m in [for (final r in trailing) r.motion, ?d.motion]) {
      if (m.snake.id >= 0) lit.addAll(m.snake.body.map(_c));
    }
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

  void _drawSnake(Canvas canvas, SnakeShape shape, Snake s) {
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
    paintSnakeBody(canvas, shape, s.color, cellPx: g.cell, tailHead: m.hydra);
    // Badges sit at fixed places of the body, so they wait while it is cut.
    if (shape.whole) {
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

  // ── burrows ──

  static const _ringTones = [Color(0xFFFFC65A), Color(0xFF63E6CF), Color(0xFFFF8C86)];

  /// The body gets darker the deeper it is in the hole.
  void _holeShade(Canvas canvas, HoleShade h) {
    if (h.strength <= 0) return;
    final c = h.at * _u, r = holeOpening * _u;
    final deep = h.entering ? c - h.way * (r * .12) : c + h.way * (r * .12);
    final rim = h.entering ? c - h.way * (r * 1.05) : c + h.way * (r * 1.05);
    const pit = Color(0xFF1F1A17);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          rim,
          deep,
          [pit.withValues(alpha: 0), pit.withValues(alpha: .42 * h.strength), pit.withValues(alpha: h.strength)],
          const [0, .5, 1],
        ),
    );
  }

  /// Lit rings, one ripple at each hole and a thin trail of light between
  /// them, in the ring colour of the pair.
  /// [ms]: time since the move began.
  void _holeGlow(Canvas canvas, HoleGlow h, double ms) {
    final tone = _ringTones[h.tone];
    final white = Color.lerp(tone, Colors.white, .55)!;
    final a = h.from * _u, b = h.to * _u;
    const ring = holeRing * _u;
    if (h.ring > 0) {
      final v = b - a, side = v.distance < 1e-6 ? Offset.zero : Offset(-v.dy, v.dx) / v.distance;
      final bow = math.min(6.0, v.distance * .16);
      final way = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(
          a.dx + v.dx * .33 + side.dx * bow,
          a.dy + v.dy * .33 + side.dy * bow,
          a.dx + v.dx * .67 - side.dx * bow,
          a.dy + v.dy * .67 - side.dy * bow,
          b.dx,
          b.dy,
        );
      final m = way.computeMetrics().first;
      final from = math.min(ring, m.length / 3), to = math.max(from, (m.length - ring) * h.reach);
      final seen = m.extractPath(from, to);
      for (final (w, alpha) in const [(3.4, .10), (1.9, .18), (.7, .75)]) {
        canvas.drawPath(seen, _stroke((w < 1 ? white : tone).withValues(alpha: alpha * h.ring), w));
      }
      // Small lights run along it, so the direction is clear.
      for (var i = 0; to - from > 2 && i < 5; i++) {
        final f = (ms / 620 + i / 5) % 1.0;
        final at = m.getTangentForOffset(from + (to - from) * f);
        if (at == null) continue;
        final s = math.sin(f * math.pi) * h.ring;
        canvas.drawCircle(at.position, 1.05, Paint()..color = tone.withValues(alpha: .3 * s));
        canvas.drawCircle(at.position, .5, Paint()..color = Colors.white.withValues(alpha: .9 * s));
      }
      for (final (c, on) in [(a, h.ring), (b, h.ring * h.reach)]) {
        for (final (w, alpha) in const [(2.2, .16), (1.2, .28), (.45, .9)]) {
          canvas.drawCircle(c, ring, _stroke((w < 1 ? white : tone).withValues(alpha: alpha * on), w));
        }
      }
    }
    for (final (c, age) in [(a, h.fromRipple), (b, h.toRipple)]) {
      if (age >= 1) continue;
      final grow = Curves.easeOut.transform(age);
      canvas.drawCircle(c, ring + grow * 3.6, _stroke(tone.withValues(alpha: .6 * (1 - age)), .9 * (1 - age * .6)));
      canvas.drawCircle(c, ring + grow * 1.8, _stroke(white.withValues(alpha: .4 * (1 - age)), .5));
    }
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

  @override
  bool shouldRepaint(BoardPainter o) =>
      o.t != t ||
      o.trailing.isNotEmpty ||
      trailing.isNotEmpty ||
      o.idle != idle ||
      o.d != d ||
      o.g.cell != g.cell ||
      !identical(o.art, art) ||
      o.golden != golden ||
      o.glow != glow;
}

class _Pose {
  const _Pose(this.points, this.dir);

  /// Head first.
  final List<Offset> points;
  final Offset dir;
}
