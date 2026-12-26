// The Settings save note must match where progress really is: only on this
// phone, on this phone until sign-in, or backed up to Google Play Games.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/ui/l10n.dart';
import 'package:snakes_slither/ui/screens/settings_screen.dart';
import 'package:snakes_slither/ui/theme/tokens.dart';

void main() {
  // The default test font is far wider than ours and would report false overflows.
  setUpAll(() async {
    for (final (family, files) in [
      ('SourceSerif4', ['SourceSerif4-Bold']),
      ('Roboto', ['Roboto-Medium', 'Roboto-Bold']),
      ('NotoSansGujarati', ['NotoSansGujarati-Medium', 'NotoSansGujarati-Bold']),
      ('NotoSansDevanagari', ['NotoSansDevanagari-Medium', 'NotoSansDevanagari-Bold']),
      ('NotoSerifGujarati', ['NotoSerifGujarati-Bold']),
      ('NotoSerifDevanagari', ['NotoSerifDevanagari-Bold']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
      }
      await loader.load();
    }
  });

  Future<void> pump(WidgetTester t, String locale, CloudSaveData? cloud) async {
    // Tall enough to build the whole list, as narrow as the smallest phone.
    t.view.physicalSize = const Size(360, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: SettingsScreen(
          settings: SettingsData(
            sound: true,
            music: true,
            haptics: true,
            colourBlind: false,
            reducedMotion: true,
            language: locale,
          ),
          onToggle: (_) {},
          onBack: () {},
          cloudSave: cloud,
          onCloudSave: () {},
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
  }

  for (final locale in ['en', 'hi', 'gu']) {
    final l = lookupAppLocalizations(Locale(locale));

    for (final (name, cloud, note, status) in [
      ('Play Games not offered', null, l.localSaveNote, null),
      ('signed out', const CloudSaveData(), l.localSaveNoteSignIn, l.cloudSaveLink),
      ('signing in', const CloudSaveData(busy: true), l.localSaveNoteSignIn, l.cloudSaveBusy),
      ('sign-in failed', const CloudSaveData(failed: true), l.localSaveNoteSignIn, l.cloudSaveRetry),
      ('signed in', const CloudSaveData(linked: true), l.cloudSaveNote, l.cloudSaveOn),
    ]) {
      testWidgets('$locale, $name: right save note and row, nothing overflows', (t) async {
        await pump(t, locale, cloud);
        for (final n in [l.localSaveNote, l.localSaveNoteSignIn, l.cloudSaveNote]) {
          expect(find.text(n), n == note ? findsOneWidget : findsNothing);
        }
        final row = find.byKey(AppKeys.settingsCloud);
        if (status == null) {
          expect(row, findsNothing);
        } else {
          final title = find.descendant(of: row, matching: find.text(l.cloudSave));
          final trailing = find.descendant(of: row, matching: find.text(status));
          expect(title, findsOneWidget);
          expect(trailing, findsOneWidget);
          expect(t.getRect(trailing).left - t.getRect(title).right, greaterThanOrEqualTo(8));
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
