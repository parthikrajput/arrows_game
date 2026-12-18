// Packs the level file the designer edits (assets/levels/phase_1.json) into
// the file the app ships (assets/levels/phase_1.json.gz). Run after every
// level change; a test fails while the two differ.
// Usage (from game_1_snakes_slither/): dart run tools/pack_levels.dart
import 'dart:convert';
import 'dart:io';

void main() {
  for (final name in ['phase_1', 'phase_1_alt']) {
    final src = File('assets/levels/$name.json');
    if (!src.existsSync()) continue;
    // Re-encode compactly so whitespace in the source never changes the asset.
    final compact = jsonEncode(jsonDecode(src.readAsStringSync()));
    final out = File('assets/levels/$name.json.gz');
    out.writeAsBytesSync(GZipCodec(level: 9).encode(utf8.encode(compact)));
    stdout.writeln('${out.path}: ${out.lengthSync()} bytes');
  }
}
