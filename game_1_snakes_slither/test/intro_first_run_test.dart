import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/app/app.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/services/audio_service.dart';
import 'package:snakes_slither/ui/intro/jungle_dawn.dart';

import 'flow_test.dart' show InstantAds;
import 'helpers.dart';

void main() {
  late SaveStore store;
  setUp(() async {
    store = await SaveStore.at(Directory.systemTemp.createTempSync('intro_first_run').path);
  });

  /// With [reduced], Home's idle animations are off so the test can settle.
  Future<void> boot(WidgetTester t, {bool reduced = true}) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reduced);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(
      SnakesSlitherApp(store: store, levels: testLevels(), ads: InstantAds(), audio: AudioService(enabled: false)),
    );
    if (reduced) {
      await t.pumpAndSettle();
    } else {
      await t.pump();
    }
  }

  testWidgets('first run: age question alone, intro plays once it is answered', (t) async {
    await boot(t);
    expect(find.byKey(AppKeys.ageGateScreen), findsOneWidget);
    expect(find.byType(JungleDawnIntro), findsNothing);

    await t.drag(find.byKey(AppKeys.ageGateWheel), const Offset(0, -52 * 3));
    await t.pumpAndSettle();
    await t.tap(find.byKey(AppKeys.ageGateContinue));
    await t.pumpAndSettle();

    expect(find.byKey(AppKeys.homeScreen), findsOneWidget);
    expect(find.byType(JungleDawnIntro), findsOneWidget);
  });

  testWidgets('later starts open Home with the full intro', (t) async {
    await t.runAsync(() => store.write('compliance', {'ageGateDone': true, 'underAge': false}));
    await boot(t, reduced: false);
    final intro = t.widget<JungleDawnIntro>(find.byType(JungleDawnIntro));
    expect(intro.mode, IntroMode.full);
    // Let the intro and its start-up timers run out before the test ends.
    await t.pump(const Duration(seconds: 5));
  });
}
