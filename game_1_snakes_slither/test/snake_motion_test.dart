// The moving snake: starts exactly as it rests, every part follows the head,
// and burrows cut the body instead of stretching it across the board.
// UI_SHOTS=<folder> also writes the frames of one burrow move of Level 82.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart' show Attempt, AttemptStatus, MoveKind, MoveResult;
import 'package:snakes_slither/contracts/ui_feedback.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/data/level_repository.dart';
import 'package:snakes_slither/features/gameplay/board_geometry.dart';
import 'package:snakes_slither/ui/board/board_art.dart';
import 'package:snakes_slither/ui/board/board_canvas.dart';
import 'package:snakes_slither/ui/board/snake_motion.dart';
import 'package:snakes_slither/ui/board/snake_painter.dart';

typedef _Move = ({int level, BoardState board, Snake snake, MoveResult move});

/// Every snake move along the solution of level [n], plus the bumps of the
/// first state.
Iterable<_Move> _moves(LevelRepository repo, int n) sync* {
  final level = repo.load(n);
  var a = Attempt.forLevel(level);
  for (final s in a.board.snakes.values) {
    final m = a.tapSnake(s.id).move;
    if (m.kind == MoveKind.bump) yield (level: n, board: a.board, snake: s, move: m);
  }
  for (final id in level.solution) {
    final i = a.play.sim.snakeIndex(id);
    if (i < 0) {
      a = a.tapObstacle(a.play.sim.mechIndex(id)).attempt;
    } else {
      final s = a.board.snakes[i];
      final out = a.tapSnake(i);
      if (s != null) yield (level: n, board: a.board, snake: s, move: out.move);
      a = out.attempt;
    }
    if (a.status != AttemptStatus.playing) return;
  }
}

MotionKind _kind(_Move m) => switch (m.move.kind) {
  MoveKind.exit => MotionKind.exit,
  MoveKind.bump => MotionKind.bump,
  MoveKind.locked => MotionKind.locked,
  MoveKind.action => m.move.lane.cells.isEmpty ? MotionKind.action : MotionKind.slide,
};

SnakeShape _rest(Snake s) => SnakeShape.of(
  [for (final c in s.body) Offset(c.x * 10 + 5, c.y * 10 + 5)],
  Offset(s.dir.dx.toDouble(), s.dir.dy.toDouble()),
  id: s.id,
);

class _Feedback implements UiFeedback {
  int ticks = 0;
  @override
  void haptic() => ticks++;
  @override
  void sound(UiSound s) {}
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await BoardArt.load();
  });

  final repo = LevelRepository.fromJsonString(File(LevelRepository.sourcePath).readAsStringSync());

  test('every move of every level starts at rest and never tears or jumps', () {
    var seen = 0, holes = 0;
    for (var n = 1; n <= repo.count; n++) {
      for (final m in _moves(repo, n)) {
        seen++;
        final kind = _kind(m);
        final plan = SnakeMotion(kind, m.snake, m.move.lane, m.board);
        if (plan.usesHole) holes++;
        final why = 'L$n snake ${m.snake.id} $kind ${m.move.lane.cells}';
        final rest = _rest(m.snake), first = plan.pieces(0, 0).single.shape;
        expect(first.whole, isTrue, reason: why);
        expect((first.headAt - rest.headAt).distance, lessThan(.03), reason: why);
        expect((first.points.last - rest.points.last).distance, lessThan(.05), reason: why);
        expect((first.dir - rest.dir).distance, lessThan(.02), reason: why);
        if (kind == MotionKind.action || kind == MotionKind.locked) continue;

        for (var i = 1; i <= 24; i++) {
          final parts = plan.pieces(i / 24, 200);
          for (final p in parts) {
            for (var k = 1; k < p.shape.points.length; k++) {
              final step = (p.shape.points[k] - p.shape.points[k - 1]).distance;
              expect(step.isFinite && step < .12, isTrue, reason: '$why at $i: gap $step');
            }
          }
          final heads = parts.where((p) => p.shape.head).length;
          expect(heads, lessThanOrEqualTo(1), reason: '$why at $i');
        }
        if (kind == MotionKind.bump) {
          final back = plan.pieces(1, 400).single.shape;
          expect((back.headAt - rest.headAt).distance, lessThan(.05), reason: why);
        }
        if (kind == MotionKind.exit) {
          final floor = Rect.fromLTWH(-.2, -.2, m.board.width + .4, m.board.height + .4);
          for (final p in plan.pieces(1, 900)) {
            expect(p.shape.points.where(floor.contains).length, lessThan(6), reason: '$why ends on the board');
          }
        }
      }
    }
    expect(seen, greaterThan(4000));
    expect(holes, greaterThan(20));
  });

  _Move burrow() => _moves(repo, 82).firstWhere((m) {
    final plan = SnakeMotion(_kind(m), m.snake, m.move.lane, m.board);
    return m.move.kind == MoveKind.exit && plan.usesHole && m.snake.color == SnakeColor.orange;
  });

  test('in a burrow the body is cut at both holes', () {
    final m = burrow();
    final plan = SnakeMotion(MotionKind.exit, m.snake, m.move.lane, m.board);
    final split = [for (var i = 0; i <= 40; i++) plan.pieces(i / 40, 300)].where((p) => p.length == 2);
    expect(split, isNotEmpty);
    expect(plan.arrivals, hasLength(2), reason: 'Level 82: one hole leads next to the other pair');
    for (final p in split) {
      final total = p.fold(0.0, (a, b) => a + b.shape.points.length * SnakeShape.step);
      expect(total, lessThan(p.first.shape.length + .5), reason: 'a part is under the ground');
    }
    expect(plan.duration.inMilliseconds, inInclusiveRange(900, 1400));
    expect(plan.glows(plan.arrivals.first, plan.duration.inMilliseconds.toDouble()).first.ring, greaterThan(.5));
  });

  testWidgets('a tick each time the head comes out, and the move ends once', (t) async {
    final m = burrow();
    final fb = _Feedback();
    final done = <int>[];
    Widget board(Motion? motion) => MaterialApp(
      home: UiFeedbackScope(
        feedback: fb,
        child: Center(
          child: BoardCanvas(
            data: BoardViewData(
              board: m.board,
              motion: motion,
              hintSnakeId: null,
              preview: null,
              hammerMode: false,
              colourBlind: false,
              reducedMotion: false,
            ),
            geometry: BoardGeometry.fit(columns: m.board.width, rows: m.board.height, avail: const Size(390, 390)),
            onMotionDone: done.add,
          ),
        ),
      ),
    );
    await t.pumpWidget(board(null));
    await t.pump();
    await t.pumpWidget(board(Motion(id: 7, kind: MotionKind.exit, snake: m.snake, lane: m.move.lane)));
    for (var i = 0; i < 100; i++) {
      await t.pump(const Duration(milliseconds: 16));
      expect(t.takeException(), isNull);
    }
    expect(fb.ticks, 2);
    expect(done, [7]);
  });

  final out = Platform.environment['UI_SHOTS'];
  testWidgets('film of the burrow move', skip: out == null, (t) async {
    for (final (name, m) in [
      ('burrow', burrow()),
      (
        'exit',
        _moves(repo, 82).firstWhere(
          (m) => m.move.kind == MoveKind.exit && m.move.lane.cells.length > 3 && m.snake.color != SnakeColor.orange,
        ),
      ),
      ('bump', _moves(repo, 19).firstWhere((m) => m.move.kind == MoveKind.bump)),
    ]) {
      final geo = BoardGeometry.fit(columns: m.board.width, rows: m.board.height, avail: const Size(390, 390));
      final plan = SnakeMotion(_kind(m), m.snake, m.move.lane, m.board);
      final motion = Motion(id: 1, kind: _kind(m), snake: m.snake, lane: m.move.lane);
      final length = plan.duration.inMilliseconds.toDouble();
      Directory('$out/motion_$name').createSync(recursive: true);
      await t.runAsync(() async {
        for (var f = 0; f * 1000 / 60 <= length + 1; f++) {
          final rec = ui.PictureRecorder();
          final c = Canvas(rec)..scale(2);
          c.drawColor(const Color(0xFFF3F1E9), BlendMode.src);
          c.translate(20, 20);
          BoardPainter(
            BoardViewData(
              board: m.board,
              motion: motion,
              hintSnakeId: null,
              preview: null,
              hammerMode: false,
              colourBlind: false,
              reducedMotion: false,
            ),
            geo,
            (f * 1000 / 60 / length).clamp(0, 1),
            0,
            plans: [plan],
            length: length,
            art: BoardArt.ready.value,
          ).paint(c, geo.size);
          final img = await rec.endRecording().toImage(
            (geo.size.width + 40).round() * 2,
            (geo.size.height + 40).round() * 2,
          );
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/motion_$name/${'$f'.padLeft(3, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
        }
      });
    }
  });
}
