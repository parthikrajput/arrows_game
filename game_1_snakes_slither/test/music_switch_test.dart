// The Music switch is offered only when the game has music to play.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/ui/l10n.dart';
import 'package:snakes_slither/ui/popups/popups.dart';
import 'package:snakes_slither/ui/theme/tokens.dart';

void main() {
  const settings = SettingsData(sound: true, music: true, haptics: true, colourBlind: false, reducedMotion: true);
  final hasMusic = Directory('assets/audio/music').existsSync();

  for (final (name, child) in [
    ('Settings', SettingsList(settings: settings, onToggle: (_) {})),
    (
      'Pause',
      PausePopup(
        settings: settings,
        onResume: () {},
        onRestart: () {},
        onMap: () {},
        onHome: () {},
        onToggle: (_) {},
        level: 5,
        moves: 2,
      ),
    ),
  ]) {
    testWidgets('$name shows Sound, and Music only with music files', (t) async {
      t.view.physicalSize = const Size(420, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Material(child: child),
        ),
      );
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Sound'), findsOneWidget);
      expect(find.text('Music'), hasMusic ? findsOneWidget : findsNothing);
    });
  }
}
