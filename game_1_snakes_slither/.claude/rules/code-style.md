# Code Style

## Always
- Done means `flutter analyze` shows no issues (lints: `flutter_lints`, see analysis_options.yaml) and `flutter test` is green. Engine changes also need `cd packages/puzzle_core && dart test`.
- Log through `AppLogger.instance.debug/info/warn/error(category, LogCodes.x, message, data)`. Every warning or error has a code from packages/puzzle_core/lib/src/logging/codes.dart (`I-`, `W-`, `E-` prefixes); add new codes there. Never use `print`.
- Analytics events go through `Analytics.log` (lib/services/analytics.dart) and only with event names already listed there.
- Rule and economy numbers come from code constants that mirror SHARED_CORE_STANDARD.md: lib/state/economy.dart, with Remote Config defaults in lib/services/remote_config.dart. Never type a price, reward or cap into a screen or route.
- Player-facing text goes through `context.l10n` (lib/ui/l10n.dart); see CLAUDE.md, Undocumented Architecture.
- Widget tests find widgets by the keys in lib/contracts/app_keys.dart. Put the key on the widget whenever a test or flow needs it.
- Keep the `// OWNER:` / `// SHARED CONTRACT.` header at the top of a file when it has one.

## Never
- Never rename existing names (variables, functions, files, save keys, mechanic IDs, booster names) to match product wording. Follow the name already used in that file.
- Never hardcode an AI prompt. If one is ever added, version it inside that feature's spec.
- Never reference a spec filename, CR number or line number in a code comment.

## Comments
- Explain why, not where or what. Plain English, one to four lines.
