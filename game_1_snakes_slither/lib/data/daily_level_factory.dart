import 'package:puzzle_core/puzzle_core.dart';
import 'package:puzzle_core/slither_engine.dart' as se;

import '../state/daily_cubit.dart';
import 'level_repository.dart';

class DailyLevelFactory {
  const DailyLevelFactory._();

  /// Mechanic each obstacle modifier is built around. The modifier only
  /// appears once the player has reached the level that introduces it.
  static const modifierMechanic = {
    DailyModifier.fogDay: 'M010',
    DailyModifier.keyHunt: 'M004',
    DailyModifier.miniBoss: 'M049',
  };

  static Level buildDailyLevel({
    required String dayKey,
    required DateTime date,
    required DailyModifier modifier,
    required int highestCleared,
    LevelRepository? levels,
  }) {
    // Same board for every player on the same day, on every platform and
    // app version (String.hashCode makes no such promise).
    final seed = stableHash(['daily', dayKey]);

    final mech = modifierMechanic[modifier];
    if (mech != null && levels != null) {
      final picked = _fromMap(levels, mech, highestCleared, seed);
      if (picked != null) return picked;
    }

    final weekday = DateTime.tryParse(dayKey)?.weekday ?? date.weekday;
    final silhouette = se.SilhouetteMask.forWeekday(weekday);
    final width = modifier == DailyModifier.bigBoard ? 8 : 7;
    final height = modifier == DailyModifier.bigBoard ? 8 : 7;
    final snakeCount = modifier == DailyModifier.bigBoard ? 10 : 8;
    final mask = silhouette.mask(width, height);

    final def = se.BoardGenerator.generate(
      'daily_$dayKey',
      se.GeneratorParams(
        width: width,
        height: height,
        snakeCount: snakeCount,
        mask: mask,
      ),
      seed,
    );

    final snakes = <int, Snake>{};
    for (var i = 0; i < def.snakes.length; i++) {
      final s = def.snakes[i];
      final dir = switch (s.dir) {
        se.Dir.up => Dir.up,
        se.Dir.down => Dir.down,
        se.Dir.left => Dir.left,
        se.Dir.right => Dir.right,
      };
      snakes[i] = Snake(
        id: i,
        ref: s.id,
        body: [for (final c in s.body) Cell(c.x, c.y)],
        dir: dir,
        color: SnakeColor.values.byName(s.color.name),
        skin: s.caterpillar ? SnakeSkin.caterpillar : SnakeSkin.snake,
      );
    }

    return Level(
      number: 0,
      tag: LevelTag.normal,
      board: BoardState(
        width: def.width,
        height: def.height,
        snakes: snakes,
        rocks: const {},
      ),
      parMoves: def.parMoves ?? def.solution.length,
      solution: def.solution,
    );
  }

  /// Fog Day, Key Hunt and Mini Boss replay a validated map level built
  /// around that mechanic, one the player has already reached. The board
  /// generator only places snakes, and these levels are known to be
  /// solvable with no hearts lost.
  static Level? _fromMap(LevelRepository levels, String mech, int highestCleared, int seed) {
    final last = highestCleared.clamp(0, levels.count);
    final candidates = [
      for (var n = 1; n <= last; n++)
        if (levels.mechanicsOf(n).contains(mech)) n,
    ];
    if (candidates.isEmpty) return null;
    try {
      final l = levels.load(candidates[seed % candidates.length]);
      return Level(
        number: 0,
        tag: l.tag,
        board: l.board,
        slot: l.slot,
        parMoves: l.parMoves,
        difficulty: l.difficulty,
        solution: l.solution,
        mechanicTypes: l.mechanicTypes,
        raw: l.raw,
      );
    } catch (_) {
      return null;
    }
  }
}
