// Where a tap counts: on the snake, beside it, beside the board, and what a
// quick second tap on a leaving snake does.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/features/gameplay/board_geometry.dart';

import 'helpers.dart';

Snake snake(int id, List<Cell> body, {Dir dir = Dir.up}) =>
    Snake(id: id, body: body, dir: dir, color: SnakeColor.green);

BoardState boardOf(List<Snake> snakes) =>
    BoardState(width: 8, height: 8, snakes: {for (final s in snakes) s.id: s}, rocks: const {});

void main() {
  // 8 cells of 36 dp.
  final geo = BoardGeometry.fit(columns: 8, rows: 8, avail: const Size(320, 320));
  final a = snake(0, const [Cell(0, 2), Cell(0, 3)]);
  final b = snake(1, const [Cell(3, 2), Cell(3, 3)]);
  final board = boardOf([a, b]);
  Offset at(double x, double y) => Offset(x * geo.cell, y * geo.cell);

  test('the whole cell beside a snake counts, and the nearest snake wins', () {
    expect(geo.cell, 36);
    expect(geo.snakeAt(board, at(.5, 2.5)), 0);
    expect(geo.snakeAt(board, at(1.5, 2.5)), 0, reason: 'middle of the next cell');
    expect(geo.snakeAt(board, at(1.7, 2.5)), 0);
    expect(geo.snakeAt(board, at(2.3, 2.5)), 1);
    expect(geo.snakeAt(board, at(.5, 1.2)), 0, reason: 'in front of the head');
    expect(geo.snakeAt(board, at(6.5, 6.5)), isNull, reason: 'too far from any snake');
  });

  test('a tap on the frame beside the board reaches the snake at the edge', () {
    expect(geo.snakeAt(board, at(-.4, 2.5)), 0);
    expect(geo.snakeAt(board, at(-1.5, 2.5)), isNull);
  });

  test('the reach is about a fingertip on big cells and never under one cell', () {
    double reach(double cell) =>
        BoardGeometry.fit(columns: 4, rows: 4, avail: Size(4 * cell + 32, 4 * cell + 32)).tapReach;
    expect(reach(30), 45);
    expect(reach(48), 56);
    expect(reach(70), 70);
  });

  test('a second tap on a leaving snake never picks its neighbour', () {
    final near = snake(2, const [Cell(1, 2), Cell(1, 3)]);
    final after = boardOf([near]);
    expect(geo.snakeAt(after, at(.8, 2.5)), 2);
    expect(geo.snakeAt(after, at(.8, 2.5), moving: [a]), 0);
    expect(geo.snakeAt(after, at(1.2, 2.5), moving: [a]), 2);
  });

  test('beside a lever the nearest thing gets the tap', () {
    final repo = testLevels();
    var seen = 0;
    for (var n = 1; n <= repo.count && seen < 20; n++) {
      final lv = repo.load(n).board;
      final g = BoardGeometry.fit(columns: lv.width, rows: lv.height, avail: const Size(390, 390));
      for (final o in lv.obstacles.where((o) => o.interactive && o.type != 'M034')) {
        for (final c in o.cells) {
          final hit = g.targetAt(lv, g.centerOf(c));
          if (hit.obstacleId == o.id) seen++;
          for (final d in Dir.values) {
            final p = g.centerOf(c) + Offset(d.dx * .6, d.dy * .6) * g.cell;
            final t = g.targetAt(lv, p);
            final under = g.cellAt(p);
            final onSnake = lv.snakes.values.any((s) => s.body.contains(under));
            final onOther = lv.obstacles.any((x) => x.interactive && x.id != o.id && x.cells.contains(under));
            if (!onSnake && !onOther && t.snakeId != null) {
              final s = lv.snakes[t.snakeId]!;
              expect(
                (g.centerOf(g.nearestCellOf(s, p)) - p).distance,
                lessThanOrEqualTo((g.centerOf(c) - p).distance + .01),
                reason: 'L$n ${o.type}',
              );
            }
          }
        }
      }
    }
    expect(seen, greaterThan(0));
  });
}
