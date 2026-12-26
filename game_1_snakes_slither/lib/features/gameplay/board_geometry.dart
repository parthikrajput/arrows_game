import 'dart:math' as math;
import 'dart:ui';

import 'package:puzzle_core/puzzle_core.dart';

/// Single source of truth for where cells are on screen. Painting (UI side)
/// and hit-testing (logic side) must both use this, or taps won't match art.
class BoardGeometry {
  BoardGeometry._(this.columns, this.rows, this.cell);

  /// Fits the board into [avail] (already excluding HUD, booster bar, banner).
  /// Side gutter 16 is applied here.
  factory BoardGeometry.fit({required int columns, required int rows, required Size avail}) {
    const gutter = 16.0;
    final cell = math
        .min((avail.width - 2 * gutter) / columns, avail.height / rows)
        .floorToDouble();
    return BoardGeometry._(columns, rows, math.max(cell, 1));
  }

  static const minCell = 29.0;
  static const maxBoardWidth = 600.0;

  final int columns;
  final int rows;
  final double cell;

  Size get size => Size(columns * cell, rows * cell);
  double get cornerRadius => 0.18 * cell;
  bool get meetsMinCell => cell >= minCell;

  Rect rectOf(Cell c) => Rect.fromLTWH(c.x * cell, c.y * cell, cell, cell);
  Offset centerOf(Cell c) => Offset((c.x + 0.5) * cell, (c.y + 0.5) * cell);

  Cell? cellAt(Offset local) {
    final x = (local.dx / cell).floor(), y = (local.dy / cell).floor();
    if (x < 0 || y < 0 || x >= columns || y >= rows) return null;
    return Cell(x, y);
  }

  /// Interactive obstacle under the finger (lever, switch, gear, lilypad,
  /// stump). These win over a snake on the same cell. A Whirl Stump is
  /// tapped on its centre seam, so the snakes inside stay tappable.
  int? interactiveAt(BoardState b, Offset local) {
    final c = cellAt(local);
    for (final o in b.obstacles) {
      if (!o.interactive || o.cells.isEmpty) continue;
      if (o.type == 'M034') {
        final xs = o.cells.map((c) => c.x), ys = o.cells.map((c) => c.y);
        final seam = Offset((xs.reduce(math.min) + 1) * cell, (ys.reduce(math.min) + 1) * cell);
        if ((seam - local).distance <= cell * .35) return o.id;
      } else if (c != null && o.cells.contains(c)) {
        return o.id;
      }
    }
    return null;
  }

  /// How far beside a snake a tap still reaches it: 1.5 cells on small cells,
  /// about a fingertip on larger ones, never less than one cell.
  double get tapReach => math.max(cell, math.min(cell * 1.5, 56));

  static List<Cell> _cellsOf(Snake s) {
    final wide = s.marks.wideSide;
    return [...s.body, if (wide != null) for (final c in s.body) c.step(wide)];
  }

  /// A snake that is sliding away is still found where it was tapped, so a
  /// quick second tap on it never picks a neighbour.
  static Iterable<Snake> _tappable(BoardState b, List<Snake> moving) => [
    ...moving,
    for (final s in b.snakes.values)
      if (!moving.any((m) => m.id == s.id)) s,
  ];

  /// Snake on the cell under the finger. The Canopy layer wins over the ground.
  int? _snakeOn(BoardState b, Offset local, List<Snake> moving) {
    final c = cellAt(local);
    if (c == null) return null;
    Snake? hit;
    for (final s in _tappable(b, moving)) {
      if (!_cellsOf(s).contains(c)) continue;
      if (hit == null || s.marks.layer > hit.marks.layer) hit = s;
    }
    return hit?.id;
  }

  double _distance(Iterable<Cell> cells, Offset local) =>
      cells.fold(double.infinity, (d, c) => math.min(d, (centerOf(c) - local).distance));

  (int?, double) _nearestSnake(BoardState b, Offset local, List<Snake> moving, [double? reach]) {
    int? best;
    var bestD = reach ?? tapReach;
    for (final s in _tappable(b, moving)) {
      if (s.marks.hidden) continue;
      final d = _distance(_cellsOf(s), local);
      if (d < bestD) {
        bestD = d;
        best = s.id;
      }
    }
    return (best, bestD);
  }

  /// Snake under the finger, or else the nearest one within [reach]
  /// ([tapReach] when not given).
  /// [local] may lie outside the board. [moving]: snakes sliding away now, as
  /// they were before their move.
  int? snakeAt(BoardState b, Offset local, {List<Snake> moving = const [], double? reach}) =>
      _snakeOn(b, local, moving) ?? _nearestSnake(b, local, moving, reach).$1;

  /// Cell of [s] nearest to the finger: picks the end of a Two-Headed Hydra
  /// when the tap lands beside it.
  Cell nearestCellOf(Snake s, Offset local) =>
      s.body.reduce((a, b) => (centerOf(b) - local).distance < (centerOf(a) - local).distance ? b : a);

  /// What a tap means: the thing under the finger, or else the nearest snake
  /// or interactive obstacle within [tapReach].
  ({int? snakeId, int? obstacleId}) targetAt(BoardState b, Offset local, {List<Snake> moving = const []}) {
    final o = interactiveAt(b, local);
    if (o != null) return (snakeId: null, obstacleId: o);
    final on = _snakeOn(b, local, moving);
    if (on != null) return (snakeId: on, obstacleId: null);
    var (snake, bestD) = _nearestSnake(b, local, moving);
    int? near;
    for (final x in b.obstacles) {
      // A Whirl Stump only turns when its middle is tapped.
      if (!x.interactive || x.type == 'M034') continue;
      final d = _distance(x.cells, local);
      if (d < bestD) {
        bestD = d;
        near = x.id;
      }
    }
    return near != null ? (snakeId: null, obstacleId: near) : (snakeId: snake, obstacleId: null);
  }

  int? rockAt(BoardState b, Offset local) {
    final c = cellAt(local);
    return c == null ? null : b.rockAt(c)?.id;
  }

  /// Hammerable obstacle (not a rock) under the finger.
  int? hammerObstacleAt(BoardState b, Offset local) {
    final c = cellAt(local);
    if (c == null) return null;
    for (final o in b.obstacles) {
      if (o.hammerable && o.cells.contains(c)) return o.id;
    }
    return null;
  }
}
