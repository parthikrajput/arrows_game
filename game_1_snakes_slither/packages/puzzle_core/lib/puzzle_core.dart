/// Shared puzzle engine. Pure Dart, no Flutter imports, synchronous.
library;

export 'src/attempt.dart';
export 'src/full_rules/way_out.dart' show Outlook, WayOut;
export 'src/play.dart' show PlayLevel, dirFromIndex, dirIndex;
export 'src/engine.dart';
export 'src/level_codec.dart';
export 'src/model.dart';
export 'src/solver.dart';
export 'src/prng.dart';
export 'src/level_validator.dart';
export 'src/level_draft_check.dart';
export 'src/full_rules/rules_check.dart';
export 'src/logging/codes.dart';
