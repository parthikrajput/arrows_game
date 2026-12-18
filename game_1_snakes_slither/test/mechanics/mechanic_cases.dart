import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/data/level_repository.dart';
import 'package:snakes_slither/data/mechanic_info.dart';

/// Mechanics whose instance can be smashed by the Hammer at level start
/// (standard §16.18). Every other mechanic object is never a Hammer target.
const hammerableAtStart = {'M001', 'M002', 'M016', 'M025', 'M027'};

/// Mechanics that can make a snake untappable for now (01 §5.5). A tap on
/// such a snake is a locked tap: wobble only, no heart, no Move.
const lockingMechanics = {'M003', 'M010', 'M013', 'M021', 'M028', 'M032', 'M033', 'M034', 'M046'};

/// Interactive cells: the player taps the obstacle itself (a Move).
const interactiveMechanics = {'M009', 'M013', 'M018', 'M034', 'M045'};

final List<Map<String, dynamic>> _all =
    ((jsonDecode(File(LevelRepository.sourcePath).readAsStringSync()) as Map)['levels'] as List)
        .cast<Map<String, dynamic>>();

final Map<String, String> _catalogNames = {
  for (final m in RegExp(r'^### (M0\d\d) — (.+?)(?: \(.+\))?\s*$', multiLine: true)
      .allMatches(File('phases/phase_1/03_OBSTACLE_CATALOG_PHASE_1.md').readAsStringSync()))
    m.group(1)!: m.group(2)!,
};

bool _uses(Map<String, dynamic> raw, String type) => (raw['mechanics'] as List).any((m) => m['type'] == type);

/// Plays one solution step; null when the step is not a legal Move.
Attempt _step(Attempt a, String id) {
  final s = a.play.sim.snakeIndex(id);
  if (s >= 0) return a.tapSnake(s).attempt;
  return a.tapObstacle(a.play.sim.mechIndex(id)).attempt;
}

/// Every state along a level's solution, start first.
Iterable<Attempt> _solutionStates(Level level) sync* {
  var a = Attempt.forLevel(level);
  yield a;
  for (final id in level.solution) {
    a = _step(a, id);
    if (a.status != AttemptStatus.playing) return;
    yield a;
  }
}

/// Positions and facing of every snake still on the board.
String _snakeLayout(Attempt a) => [
  for (final s in a.board.snakes.values) '${s.id}:${s.body.map((c) => '${c.x},${c.y}').join(' ')}:${s.dir}',
].join('|');

/// The six catalog cases for one mechanic (07 §14 QA-MECH-Mxxx):
/// rule, bump, locked tap, Hammer, solver, intro card.
void mechanicCases(String type) {
  final n = int.parse(type.substring(1));
  final introLevel = n * 10 + 1;
  final levels = [for (final raw in _all) if (_uses(raw, type)) raw];

  group('$type ${_catalogNames[type]}', () {
    test('rule: introduced at L$introLevel; every level using it wins ★★★ by its solution', () {
      expect(levels, isNotEmpty);
      expect(levels.first['level'], introLevel, reason: 'block table: $type is the x1 intro of L$introLevel');
      expect(levels.first['slot'], 'intro');
      for (final raw in levels) {
        final level = LevelCodec.decodePlay(raw);
        var a = Attempt.forLevel(level);
        for (final id in level.solution) {
          final before = a.moves;
          a = _step(a, id);
          expect(a.moves, before + 1, reason: 'L${level.number} step $id must be a legal Move');
        }
        expect(a.status, AttemptStatus.won, reason: 'L${level.number}');
        expect(a.stars, 3, reason: 'L${level.number}');
        expect(a.heartsLost, 0, reason: 'L${level.number}');
      }
    });

    test('bump: blocked tap = −1 heart, +1 Move, snakes stay put', () {
      var checked = 0;
      for (final raw in levels.take(10)) {
        for (final a in _solutionStates(LevelCodec.decodePlay(raw))) {
          for (final s in a.board.snakes.keys) {
            final out = a.tapSnake(s);
            if (out.move.kind != MoveKind.bump) continue;
            expect(out.attempt.moves, a.moves + 1);
            expect(out.attempt.hearts, a.hearts - out.move.heartEvents.clamp(1, a.hearts));
            expect(_snakeLayout(out.attempt), _snakeLayout(a), reason: 'a bump never moves a snake');
            checked++;
            if (checked >= 5) return;
          }
        }
      }
      expect(checked, greaterThan(0), reason: 'no bump found on any $type level');
    });

    test(
      lockingMechanics.contains(type)
          ? 'locked: tap on a $type-locked snake = wobble, no heart, no Move'
          : 'locked: $type never locks a snake',
      () {
        var lockedTaps = 0;
        for (final raw in levels.take(12)) {
          final level = LevelCodec.decodePlay(raw);
          final states = [..._solutionStates(level)];
          // Turning a lilypad or stump can leave the head facing its own body.
          if (type == 'M013' || type == 'M034') states.addAll(_turnedStates(level, type));
          for (final a in states) {
            for (final s in a.board.snakes.keys) {
              final out = a.tapSnake(s);
              if (out.move.kind != MoveKind.locked) continue;
              final reason = out.move.lockReason;
              if (!lockingMechanics.contains(type)) {
                expect(reason, isNot(type), reason: '$type must not lock snakes');
                continue;
              }
              if (reason != type && reason != 'tangled') continue;
              if (reason == 'tangled' && !_hasLinkedMechanic(level, type)) continue;
              expect(out.attempt.moves, a.moves, reason: 'locked tap is not a Move');
              expect(out.attempt.hearts, a.hearts, reason: 'locked tap costs no heart');
              lockedTaps++;
            }
            // A stump with a snake half inside cannot turn: the stump tap is locked.
            if (interactiveMechanics.contains(type)) {
              for (var i = 0; i < a.play.lv.mechs.length; i++) {
                if (a.play.lv.mechs[i].type != type) continue;
                final out = a.tapObstacle(i);
                if (out.move.kind != MoveKind.locked) continue;
                expect(out.attempt.moves, a.moves, reason: 'locked tap is not a Move');
                expect(out.attempt.hearts, a.hearts, reason: 'locked tap costs no heart');
                if (lockingMechanics.contains(type)) lockedTaps++;
              }
            }
          }
        }
        if (lockingMechanics.contains(type)) {
          expect(lockedTaps, greaterThan(0), reason: 'no $type locked tap found');
        }
      },
    );

    test('Hammer: ${hammerableAtStart.contains(type) ? 'smashes it, no Move' : 'never a target'}', () {
      var instances = 0;
      for (final raw in levels.take(8)) {
        final level = LevelCodec.decodePlay(raw);
        final a = Attempt.forLevel(level);
        final mechs = raw['mechanics'] as List;
        for (var i = 0; i < mechs.length; i++) {
          final m = mechs[i] as Map;
          if (m['type'] != type) continue;
          instances++;
          final expected = hammerableAtStart.contains(type);
          expect(m['hammerable'], expected, reason: 'L${level.number} ${m['id']} JSON hammerable');
          final cells = (m['cells'] as List?) ?? const [];
          final cell = cells.isEmpty ? null : Cell((cells.first as List)[0] as int, (cells.first as List)[1] as int);
          expect(a.canHammerObstacle(i, cell: cell), expected, reason: 'L${level.number} ${m['id']}');
          if (expected) {
            final after = a.hammerObstacle(i, cell: cell);
            expect(after.moves, a.moves, reason: 'Hammer is not a Move');
            expect(after.hearts, a.hearts);
            expect(after.play.sim.key(after.st), isNot(a.play.sim.key(a.st)), reason: 'Hammer changed nothing');
          }
        }
      }
      expect(instances, greaterThan(0));
    });

    test('solver: Hint on every solution state; solver solves off the stored solution; replay is deterministic', () {
      final level = LevelCodec.decodePlay(levels.first);
      final states = [..._solutionStates(level)];
      for (final a in states) {
        expect(a.nextHint(solution: level.solution), isNotNull, reason: 'Hint at move ${a.moves}');
      }
      // Without the stored solution the on-device solver (50k-node budget)
      // must still find the way from a state a few Moves before the end.
      final near = states[(states.length - 4).clamp(0, states.length - 1)];
      expect(near.nextHint(), isNotNull, reason: 'solver from move ${near.moves}');
      List<String> keys() => [for (final a in _solutionStates(level)) a.play.sim.key(a.st)];
      final first = keys();
      expect(first.toSet().length, first.length, reason: 'every Move must change the solver key');
      expect(keys(), first, reason: 'same state + same Move = same result');
    });

    test('intro card: name and rule match the catalog', () {
      final info = mechanicInfo[type];
      expect(info, isNotNull);
      expect(info!.name, _catalogNames[type]);
      expect(info.rule.trim(), isNotEmpty);
    });
  });
}

bool _hasLinkedMechanic(Level level, String type) => level.mechanicTypes.contains(type);

/// States after turning each lilypad / stump 1–3 times from the start.
Iterable<Attempt> _turnedStates(Level level, String type) sync* {
  final start = Attempt.forLevel(level);
  for (var i = 0; i < start.play.lv.mechs.length; i++) {
    if (start.play.lv.mechs[i].type != type) continue;
    var a = start;
    for (var turn = 0; turn < 3; turn++) {
      final out = a.tapObstacle(i);
      if (out.move.kind != MoveKind.action) break;
      a = out.attempt;
      if (a.status != AttemptStatus.playing) break;
      yield a;
    }
  }
}
