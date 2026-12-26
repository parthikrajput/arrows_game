import 'rules.dart';

/// Whether a board can still be cleared.
enum Outlook {
  /// A winning order exists.
  winnable,

  /// Proven: every move the player can make was followed, none leads to a win.
  stuck,

  /// The search budget ran out first. Never treat this as stuck.
  unknown,
}

class WayOut {
  const WayOut._(this.outlook, {this.path, this.first});
  static const unknown = WayOut._(Outlook.unknown);

  final Outlook outlook;

  /// Action ids that win without a bump or a lost heart, or null.
  final List<String>? path;

  /// Next move to make. Set without [path] when the only way out costs a
  /// heart later on; null when the way out starts with a bump.
  final String? first;
}

/// Looks for a way to clear the board from [from].
///
/// First under the [strict] rules (no bumps, no lost hearts), trying [plan]
/// as it is and then using it as the order to try moves in. If that finds
/// nothing, everything the player could do under the [play] rules is
/// followed, bumps included, which either finds a costly way out or proves
/// there is none. Boosters are not counted.
WayOut findWayOut(
  Sim strict,
  Sim play,
  St from, {
  List<String> plan = const [],
  required int hintLimit,
  required int stuckLimit,
}) {
  if (_wins(strict, from, plan)) return WayOut._(Outlook.winnable, path: plan, first: plan.first);
  final s = _Search(strict, plan, hintLimit, everyMove: false)..run(from);
  if (s.outlook == Outlook.winnable) return WayOut._(Outlook.winnable, path: s.path, first: s.path.first);
  final p = _Search(play, plan, stuckLimit, everyMove: true)..run(from);
  if (p.outlook != Outlook.winnable) return WayOut._(p.outlook);
  return WayOut._(Outlook.winnable, first: p.path.first == _bump ? null : p.path.first);
}

const _bump = '';

bool _wins(Sim sim, St from, List<String> plan) {
  if (plan.isEmpty) return false;
  var st = from;
  for (final id in plan) {
    if (sim.won(st)) return false;
    final o = sim.apply(st, id);
    if (o.kind < 0) return false;
    st = o.next!;
  }
  return sim.won(st);
}

/// Depth-first search that never looks at the same board twice, so it ends
/// once every reachable board was seen.
class _Search {
  _Search(this.sim, List<String> plan, this.limit, {required this.everyMove})
    : _rank = {for (var i = plan.length - 1; i >= 0; i--) plan[i]: i};
  final Sim sim;
  final int limit;

  /// Also bumps and the far end of a Two-Headed Hydra.
  final bool everyMove;
  final Map<String, int> _rank;

  Outlook outlook = Outlook.unknown;
  final path = <String>[];

  void run(St from) {
    final seen = {sim.key(from)};
    final open = [_moves(from)];
    while (open.isNotEmpty) {
      if (open.last.isEmpty) {
        open.removeLast();
        if (path.isNotEmpty) path.removeLast();
        continue;
      }
      final (id, st) = open.last.removeLast();
      if (sim.won(st)) {
        path.add(id);
        outlook = Outlook.winnable;
        return;
      }
      if (!seen.add(sim.key(st))) continue;
      if (seen.length > limit) return;
      path.add(id);
      open.add(_moves(st));
    }
    outlook = Outlook.stuck;
  }

  /// Moves from [st], the most promising last: exits before other moves,
  /// each in the order of the plan, and a bump only when all else failed.
  List<(String, St)> _moves(St st) {
    final exits = <(String, St)>[], others = <(String, St)>[];
    var canBump = false;
    void add(String id, Outcome o) {
      if (o.kind == 0) {
        exits.add((id, o.next!));
      } else if (o.kind == 1) {
        others.add((id, o.next!));
      } else if (o.fail != Fail.locked && o.fail != Fail.notInteractive) {
        canBump = true;
      }
    }

    for (final id in sim.actions(st)) {
      add(id, sim.apply(st, id));
      if (!everyMove) continue;
      final s = sim.snakeIndex(id);
      if (s >= 0 && sim.lv.snakes[s].hydra) add(id, sim.tapSnake(st, s, tail: true));
    }
    int byPlan((String, St) a, (String, St) b) => (_rank[b.$1] ?? 1 << 20).compareTo(_rank[a.$1] ?? 1 << 20);
    exits.sort(byPlan);
    others.sort(byPlan);
    return [if (everyMove && canBump) (_bump, sim.bump(st).next!), ...others, ...exits];
  }
}
