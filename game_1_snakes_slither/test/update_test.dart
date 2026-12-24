import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/app/app.dart';
import 'package:snakes_slither/contracts/app_info.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/services/audio_service.dart';
import 'package:snakes_slither/services/remote_config.dart';
import 'package:snakes_slither/state/update_cubit.dart';

import 'flow_test.dart' show InstantAds;
import 'helpers.dart';

void main() {
  tearDown(RemoteValues.reset);

  test('no newer build: nothing to show', () {
    expect(UpdateCubit(latest: 0, minimum: 0).state.show, isFalse);
    expect(UpdateCubit(latest: appBuild, minimum: 0).state.show, isFalse);
  });

  test('newer build: shown until Later, again next launch', () {
    final c = UpdateCubit(latest: appBuild + 1, minimum: 0);
    expect(c.state.show, isTrue);
    c.later();
    expect(c.state.show, isFalse);
    expect(UpdateCubit(latest: appBuild + 1, minimum: 0).state.show, isTrue);
  });

  test('after updating, this build is the newest and it stays quiet', () {
    // The player installed the build Remote Config names.
    expect(UpdateCubit(latest: appBuild, minimum: appBuild).state.show, isFalse);
  });

  test('below the minimum: forced, Later does nothing', () {
    final c = UpdateCubit(latest: appBuild + 2, minimum: appBuild + 1);
    expect(c.state.forced, isTrue);
    c.later();
    expect(c.state.show, isTrue);
  });

  group('Home', () {
    late SaveStore store;
    setUp(() async {
      store = await SaveStore.at(Directory.systemTemp.createTempSync('update').path);
      await store.write('compliance', {'ageGateDone': true, 'underAge': false});
    });

    Future<void> boot(WidgetTester t) async {
      t.view.physicalSize = const Size(412 * 3, 915 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pumpWidget(
        SnakesSlitherApp(store: store, levels: testLevels(), ads: InstantAds(), audio: AudioService(enabled: false)),
      );
      await t.pumpAndSettle();
    }

    testWidgets('a newer build shows the popup; Later closes it', (t) async {
      RemoteValues.apply({'latest_version_code': appBuild + 1});
      await boot(t);
      expect(find.byKey(AppKeys.updatePopup), findsOneWidget);
      await t.tap(find.byKey(AppKeys.updateLater));
      await t.pumpAndSettle();
      expect(find.byKey(AppKeys.updatePopup), findsNothing);
      expect(find.byKey(AppKeys.homeScreen), findsOneWidget);
    });

    testWidgets('same build: no popup', (t) async {
      RemoteValues.apply({'latest_version_code': appBuild});
      await boot(t);
      expect(find.byKey(AppKeys.updatePopup), findsNothing);
    });

    testWidgets('forced update has no Later', (t) async {
      RemoteValues.apply({'latest_version_code': appBuild + 1, 'min_version_code': appBuild + 1});
      await boot(t);
      expect(find.byKey(AppKeys.updatePopup), findsOneWidget);
      expect(find.byKey(AppKeys.updateLater), findsNothing);
    });
  });
}
