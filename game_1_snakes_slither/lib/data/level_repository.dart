import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:puzzle_core/puzzle_core.dart';

/// Phase 1 levels from assets/levels/phase_1.json.gz (schema v3). The level
/// designer owns that file; it must pass
/// `dart run packages/puzzle_core/bin/validate_levels.dart`.
///
/// Levels are decoded on first use: building the rules for all 500 at launch
/// would cost far more than one level load.
class LevelRepository {
  LevelRepository(List<Map<String, dynamic>> raws) : _raws = raws {
    for (var i = 0; i < raws.length; i++) {
      if (raws[i]['level'] != i + 1) {
        throw LevelFormatException(
          'level list must be 1..N in order; found L${raws[i]['level']} at position ${i + 1}',
        );
      }
    }
  }

  /// The file the app ships (built from [sourcePath] by tools/pack_levels.dart).
  static const assetPath = 'assets/levels/phase_1.json.gz';

  /// Pre-validated replacement levels, swapped in by Remote Config
  /// `levelOverrides` when a live level tests badly.
  static const altAssetPath = 'assets/levels/phase_1_alt.json.gz';

  /// The file the level designer edits.
  static const sourcePath = 'assets/levels/phase_1.json';

  /// Unzipping and parsing run on a background isolate so the first frame
  /// never waits for them. [overrides] are level numbers to take from the
  /// alternate file; a number the alternate file lacks keeps its level.
  static Future<LevelRepository> loadAsset({AssetBundle? bundle, Set<int> overrides = const {}}) async {
    final b = bundle ?? rootBundle;
    final main = await b.load(assetPath);
    final alt = overrides.isEmpty ? null : await _tryLoad(b, altAssetPath);
    final mainBytes = main.buffer.asUint8List(main.offsetInBytes, main.lengthInBytes);
    final altBytes = alt?.buffer.asUint8List(alt.offsetInBytes, alt.lengthInBytes);
    return LevelRepository(
      await Isolate.run(() => applyOverrides(
            _parse(_gunzip(mainBytes)),
            altBytes == null ? const [] : _parse(_gunzip(altBytes)),
            overrides,
          )),
    );
  }

  static Future<ByteData?> _tryLoad(AssetBundle b, String path) async {
    try {
      return await b.load(path);
    } catch (_) {
      return null;
    }
  }

  static String _gunzip(Uint8List bytes) => utf8.decode(gzip.decode(bytes));

  static List<Map<String, dynamic>> _parse(String json) =>
      ((jsonDecode(json) as Map<String, dynamic>)['levels'] as List).cast<Map<String, dynamic>>();

  /// Replaces each level in [overrides] with the alternate of the same
  /// number. Alternates are validated in CI like the main file.
  static List<Map<String, dynamic>> applyOverrides(
    List<Map<String, dynamic>> main,
    List<Map<String, dynamic>> alt,
    Set<int> overrides,
  ) {
    if (overrides.isEmpty || alt.isEmpty) return main;
    final byNumber = {for (final a in alt) a['level'] as int: a};
    return [
      for (final m in main)
        if (overrides.contains(m['level']) && byNumber[m['level']] != null) byNumber[m['level']]! else m,
    ];
  }

  factory LevelRepository.fromJsonString(String json) => LevelRepository(
    ((jsonDecode(json) as Map<String, dynamic>)['levels'] as List).cast<Map<String, dynamic>>(),
  );

  /// Already decoded levels (a test or a generator built them).
  factory LevelRepository.ofLevels(List<Level> levels) =>
      LevelRepository._decoded({for (final l in levels) l.number: l}, levels.length);

  LevelRepository._decoded(Map<int, Level> cache, int count)
    : _raws = const [],
      _count = count {
    _cache.addAll(cache);
  }

  final List<Map<String, dynamic>> _raws;
  int? _count;
  final _cache = <int, Level>{};

  int get count => _count ?? _raws.length;

  /// Throws [RangeError] for an unknown level and [LevelFormatException] for
  /// a broken one; the gameplay route turns both into "Level unavailable".
  Level load(int number) {
    if (!exists(number)) throw RangeError.range(number, 1, count, 'level');
    return _cache[number] ??= LevelCodec.decodePlay(_raws[number - 1]);
  }

  bool exists(int number) => number >= 1 && number <= count;

  /// Tag without building the level (the map needs it for every node).
  LevelTag tagOf(int number) {
    final hit = _cache[number];
    if (hit != null) return hit.tag;
    return LevelTag.values.byName(_raws[number - 1]['tag'] as String);
  }

  /// Par moves (solution length) of a level.
  int parMovesOf(int number) {
    if (!exists(number)) return 0;
    final hit = _cache[number];
    if (hit != null) return hit.parMoves;
    return _raws[number - 1]['par_moves'] as int? ?? 0;
  }

  /// Difficulty score of a level.
  double difficultyOf(int number) {
    if (!exists(number)) return 0.0;
    final hit = _cache[number];
    if (hit != null) return hit.difficulty;
    return (_raws[number - 1]['difficulty'] as num?)?.toDouble() ?? 0.0;
  }

  /// Mechanic codes used in a level (e.g. M001, M002).
  List<String> mechanicsOf(int number) {
    if (!exists(number)) return const [];
    final hit = _cache[number];
    if (hit != null) return hit.mechanicTypes;
    return [
      for (final m in (_raws[number - 1]['mechanics'] as List? ?? const []))
        (m as Map)['type'] as String,
    ];
  }

  /// Mechanic type a level introduces (first level using it), for the
  /// "NEW!" badge and the intro card.
  String? introducesMechanic(int number) => _intros[number];

  late final Map<int, String> _intros = () {
    final seen = <String>{};
    final out = <int, String>{};
    for (var n = 1; n <= count; n++) {
      final types = _cache[n]?.mechanicTypes ??
          [for (final m in (_raws[n - 1]['mechanics'] as List? ?? const [])) (m as Map)['type'] as String];
      for (final t in types.toSet().toList()..sort()) {
        if (seen.add(t)) out[n] = t;
      }
    }
    return out;
  }();
}
