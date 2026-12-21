import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/ui/board/snake_motion.dart';

import 'helpers.dart';

void main() {
  test('move durations follow vfx-and-juice §3.1 rules', () {
    final s = Snake(id: 0, body: const [Cell(1, 1), Cell(1, 2)], dir: Dir.up, color: SnakeColor.green);
    const shortLane = LaneTrace(cells: [Cell(1, 0)], blocker: null);
    const longLane = LaneTrace(
      cells: [Cell(1, 0), Cell(2, 0), Cell(3, 0), Cell(4, 0), Cell(5, 0), Cell(6, 0), Cell(7, 0), Cell(8, 0), Cell(9, 0), Cell(10, 0), Cell(11, 0), Cell(12, 0)],
      blocker: null,
    );

    expect(SnakeMotion.durationFor(MotionKind.exit, shortLane, s).inMilliseconds, 380);
    expect(SnakeMotion.durationFor(MotionKind.exit, longLane, s).inMilliseconds, 720);
    expect(SnakeMotion.durationFor(MotionKind.exit, shortLane, s, hasBurrow: true).inMilliseconds, 900);
    expect(SnakeMotion.durationFor(MotionKind.exit, longLane, s, hasBurrow: true).inMilliseconds, 1320);
    expect(SnakeMotion.durationFor(MotionKind.exit, longLane, s, golden: true).inMilliseconds, 450);
    expect(SnakeMotion.durationFor(MotionKind.bump, shortLane, s).inMilliseconds, 380);
    expect(SnakeMotion.durationFor(MotionKind.bump, shortLane, s, hasBurrow: true).inMilliseconds, 800);
    expect(SnakeMotion.durationFor(MotionKind.exit, longLane, s, reduced: true).inMilliseconds, 150);
  });

  test('SnakeMotion evaluates every move of all 500 levels cleanly', () {
    final repo = testLevels();
    for (var n = 1; n <= repo.count; n++) {
      final lv = repo.load(n);
      var a = Attempt.forLevel(lv);
      for (final stepId in lv.solution) {
        final snakeEntry = a.board.snakes.values.where((s) => s.ref == stepId).firstOrNull;
        if (snakeEntry != null) {
          final out = a.tapSnake(snakeEntry.id);
          final sm = SnakeMotion.forMove(
            snakeEntry,
            out.move.lane,
            board: a.board,
            endHere: out.move.kind == MoveKind.action,
          );
          final f0 = sm.evaluate(0.0);
          expect(f0.shape.headAt, sm.rest.headAt, reason: 'L$n $stepId t=0');
          expect(f0.shape.points.length, sm.rest.points.length, reason: 'L$n $stepId len');

          for (final t in const [0.25, 0.5, 0.75, 1.0]) {
            final f = sm.evaluate(t);
            expect(f.shape.points.length, greaterThanOrEqualTo(2), reason: 'L$n $stepId t=$t');
            for (final p in f.shape.points) {
              expect(p.dx.isFinite && p.dy.isFinite, isTrue, reason: 'L$n $stepId finite');
            }
          }
          a = out.attempt;
        } else {
          final obs = a.board.obstacles.firstWhere((o) => o.ref == stepId);
          a = a.tapObstacle(obs.id).attempt;
        }
      }
      expect(a.status, AttemptStatus.won, reason: 'L$n');
    }
  });

  test('burrow hops track splitByBurrow and emergence on L81', () {
    final repo = testLevels();
    final lv = repo.load(81);
    var a = Attempt.forLevel(lv);
    var sawHop = false;
    for (final stepId in lv.solution) {
      final s = a.board.snakes.values.where((x) => x.ref == stepId).firstOrNull;
      if (s == null) {
        final obs = a.board.obstacles.firstWhere((o) => o.ref == stepId);
        a = a.tapObstacle(obs.id).attempt;
        continue;
      }
      final out = a.tapSnake(s.id);
      if (SnakeMotion.laneHasBurrow(out.move.lane, a.board)) {
        final sm = SnakeMotion.forMove(s, out.move.lane, board: a.board);
        expect(sm.hops, isNotEmpty);
        final mid = sm.evaluate(0.45);
        expect(mid.activeHops, isNotEmpty);
        sawHop = true;
      }
      a = out.attempt;
    }
    expect(sawHop, isTrue);
  });
}
