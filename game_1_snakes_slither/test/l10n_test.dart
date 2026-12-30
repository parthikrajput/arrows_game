import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/ui/l10n.dart';

void main() {
  test('the game is English only and no text is empty', () {
    expect(AppLocalizations.supportedLocales, const [Locale('en')]);
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    for (final k in en.keys.where((k) => !k.startsWith('@'))) {
      expect((en[k] as String).trim(), isNotEmpty, reason: k);
    }
  });

  Future<String> render(WidgetTester tester, {required bool delegates}) async {
    late String text;
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: delegates ? AppLocalizations.localizationsDelegates : null,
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

  testWidgets('a phone set to another language still gets English', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('hi', 'IN'), Locale('gu', 'IN')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    expect(await render(tester, delegates: true), 'Level 12');
  });

  testWidgets('screens pumped without the app delegates fall back to English', (tester) async {
    expect(await render(tester, delegates: false), 'Level 12');
  });
}
