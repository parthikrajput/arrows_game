import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/data/level_repository.dart';

Object? _readGz(String path) => jsonDecode(utf8.decode(gzip.decode(File(path).readAsBytesSync())));
Object? _readJson(String path) => jsonDecode(File(path).readAsStringSync());

void main() {
  test('shipped .gz matches the designer file (run tools/pack_levels.dart)', () {
    expect(_readGz(LevelRepository.assetPath), _readJson(LevelRepository.sourcePath));
  });

  test('alternate .gz matches its source', () {
    expect(_readGz(LevelRepository.altAssetPath), _readJson('assets/levels/phase_1_alt.json'));
  });

  test('alternate levels are numbered within Phase 1 and unique', () {
    final alt = ((_readJson('assets/levels/phase_1_alt.json') as Map)['levels'] as List).cast<Map>();
    final numbers = [for (final a in alt) a['level'] as int];
    expect(numbers.toSet().length, numbers.length);
    expect(numbers.every((n) => n >= 1 && n <= 500), isTrue);
  });

  group('levelOverrides', () {
    final main = [
      for (var i = 1; i <= 3; i++) <String, dynamic>{'level': i, 'v': 'main'},
    ];
    final alt = [
      <String, dynamic>{'level': 2, 'v': 'alt'},
    ];

    test('swaps only listed levels that have an alternate', () {
      final out = LevelRepository.applyOverrides(main, alt, {2, 3});
      expect([for (final l in out) l['v']], ['main', 'alt', 'main']);
    });

    test('no overrides keeps the main file', () {
      expect(LevelRepository.applyOverrides(main, alt, {}), same(main));
    });
  });
}
