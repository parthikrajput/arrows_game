import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/app/app.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/l10n/app_localizations.dart';
import 'package:snakes_slither/services/ads_service.dart';
import 'package:snakes_slither/services/audio_service.dart';
import 'package:snakes_slither/ui/popups/popups.dart';
import 'package:snakes_slither/ui/theme/tokens.dart';

import 'flow_test.dart' show InstantAds, go;
import 'helpers.dart';

const _bannerKey = Key('test-banner');

class _BannerAds extends InstantAds {
  @override
  Widget banner() => const SizedBox.expand(key: _bannerKey);
}

void main() {
  group('failed loads', () {
    testWidgets('wait 30, 60, 120 seconds, then stop', (t) async {
      final retry = AdRetry();
      var loads = 0;
      void fail() {
        loads++;
        retry.schedule(fail);
      }

      fail();
      for (final (wait, expected) in [(29, 1), (1, 2), (59, 2), (1, 3), (119, 3), (1, 4), (7200, 4)]) {
        await t.pump(Duration(seconds: wait));
        expect(loads, expected);
      }
    });

    testWidgets('a load that works starts the count again', (t) async {
      final retry = AdRetry();
      var loads = 0;
      for (var i = 0; i < 5; i++) {
        retry.schedule(() => loads++);
        await t.pump(const Duration(minutes: 5));
      }
      expect(loads, 3);
      retry.reset();
      retry.schedule(() => loads++);
      await t.pump(const Duration(seconds: 30));
      expect(loads, 4);
    });

    testWidgets('coming back to the game tries a failed load again, once', (t) async {
      final retry = AdRetry();
      var loads = 0;
      retry.resume();
      expect(loads, 0);
      for (var i = 0; i < 5; i++) {
        retry.schedule(() => loads++);
        await t.pump(const Duration(minutes: 5));
      }
      expect(loads, 3);
      retry.resume();
      retry.resume();
      expect(loads, 4);
    });
  });

  test('the banner strip always has room for a 320x50 ad and stays small', () {
    expect(bannerReserveFor(320), 50);
    expect(bannerReserveFor(360), 57);
    expect(bannerReserveFor(412), 65);
    expect(bannerReserveFor(1200), 90);
  });

  group('banner on Home and Map', () {
    // Real letter widths: the test font is too wide for a 360 dp phone.
    setUpAll(() async {
      final bytes = File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync();
      await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    });

    Future<void> boot(WidgetTester t, int cleared) async {
      t.view.physicalSize = const Size(360 * 3, 740 * 3);
      t.view.devicePixelRatio = 3;
      // A phone with a three-button navigation bar.
      t.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
      t.view.viewPadding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
      addTearDown(t.view.reset);
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      late SaveStore store;
      await t.runAsync(() async {
        store = await SaveStore.at(Directory.systemTemp.createTempSync('ads').path);
        await store.write('compliance', {'ageGateDone': true, 'underAge': false});
        await store.write('tutorial', {
          'seen': ['starter_popup'],
        });
        await store.write('progress', {
          'highestCleared': cleared,
          'bestStars': {for (var n = 1; n <= cleared; n++) '$n': 3},
        });
      });
      await t.pumpWidget(
        SnakesSlitherApp(store: store, levels: testLevels(), ads: _BannerAds(), audio: AudioService(enabled: false)),
      );
      await t.pumpAndSettle();
    }

    testWidgets('none before Level 11', (t) async {
      await boot(t, 9);
      expect(find.byKey(_bannerKey), findsNothing);
      await go(t, AppKeys.homeMap);
      expect(find.byKey(AppKeys.mapScreen), findsOneWidget);
      expect(find.byKey(_bannerKey), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('from Level 11, above the navigation bar', (t) async {
      await boot(t, 10);
      expect(t.getRect(find.byKey(_bannerKey)), const Rect.fromLTRB(0, 740 - 48 - 57, 360, 740 - 48));
      await go(t, AppKeys.homeMap);
      expect(find.byKey(AppKeys.mapScreen), findsOneWidget);
      expect(t.getRect(find.byKey(_bannerKey)), const Rect.fromLTRB(0, 740 - 48 - 57, 360, 740 - 48));
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('Claim 2X is off and says so while no ad is loaded', (t) async {
    var taps = 0;
    Future<void> show({required bool ad, bool busy = false}) => t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LevelCompletePopup(
          data: const LevelCompleteData(
            level: 12,
            stars: 3,
            clearCoins: 20,
            starBonus: 20,
            canDouble: true,
            doubled: false,
            hasNext: true,
          ),
          adBusy: busy,
          adAvailable: ad,
          onDouble: () => taps++,
          onNext: () {},
          onMap: () {},
        ),
      ),
    );
    await show(ad: false);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Ad unavailable'), findsOneWidget);
    await t.tap(find.byKey(AppKeys.claimDouble));
    expect(taps, 0);
    await show(ad: true);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Ad unavailable'), findsNothing);
    await t.tap(find.byKey(AppKeys.claimDouble));
    await t.pump(const Duration(seconds: 1));
    expect(taps, 1);
    await t.pumpWidget(const SizedBox());
  });
}
