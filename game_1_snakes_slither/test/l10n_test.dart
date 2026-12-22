import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/ui/l10n.dart';

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> _placeholders(String s) => RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m.group(1)!).toSet();

void main() {
  final en = _arb('en');
  final keys = en.keys.where((k) => !k.startsWith('@')).toSet();

  for (final locale in ['gu', 'hi']) {
    test('$locale has every English text with the same placeholders', () {
      final other = _arb(locale);
      final otherKeys = other.keys.where((k) => !k.startsWith('@')).toSet();
      expect(keys.difference(otherKeys), isEmpty, reason: 'missing in $locale');
      expect(otherKeys.difference(keys), isEmpty, reason: 'extra in $locale');
      for (final k in keys) {
        expect(_placeholders(other[k] as String), _placeholders(en[k] as String), reason: '$locale "$k"');
        expect((other[k] as String).trim(), isNotEmpty, reason: '$locale "$k"');
      }
    });
  }

  Future<String> render(WidgetTester tester, Locale? locale) async {
    late String text;
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: locale == null ? null : AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) {
            text = context.l10n.levelN(12);
            return const SizedBox();
          },
        ),
      ),
    );
    return text;
  }

  testWidgets('the chosen language is shown', (tester) async {
    expect(await render(tester, const Locale('gu')), 'લેવલ 12');
    expect(await render(tester, const Locale('hi')), 'लेवल 12');
    expect(await render(tester, const Locale('en')), 'Level 12');
  });

  testWidgets('screens pumped without the app delegates fall back to English', (tester) async {
    expect(await render(tester, null), 'Level 12');
  });
}
