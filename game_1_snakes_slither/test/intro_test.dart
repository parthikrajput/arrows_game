import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/ui/intro/intro_stage.dart';
import 'package:snakes_slither/ui/intro/jungle_dawn.dart';

const _play = Key('play');
const _other = Key('other');

Widget _app({
  required IntroMode mode,
  required VoidCallback onPlay,
  required VoidCallback onOther,
  VoidCallback? onDone,
}) => MaterialApp(
  builder: (c, child) => JungleDawnIntro(mode: mode, playKey: _play, onDone: onDone, child: child!),
  home: Scaffold(
    body: Column(
      children: [
        TextButton(key: _other, onPressed: onOther, child: const Text('other')),
        const SizedBox(height: 200),
        TextButton(key: _play, onPressed: onPlay, child: const Text('Play')),
      ],
    ),
  ),
);

void main() {
  mainFull();

  testWidgets('a tap on Play during the intro launches at once', (t) async {
    var played = 0, other = 0;
    await t.pumpWidget(_app(mode: IntroMode.full, onPlay: () => played++, onOther: () => other++));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(_play), warnIfMissed: false);
    await t.pump();
    expect(played, 1);
    await t.pumpAndSettle();
  });

  testWidgets('any other tap skips the intro within 120 ms and is not delivered', (t) async {
    var done = false, other = 0;
    await t.pumpWidget(_app(mode: IntroMode.full, onPlay: () {}, onOther: () => other++, onDone: () => done = true));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(_other), warnIfMissed: false);
    await t.pump(); // the sped-up animation starts on this frame
    await t.pump(const Duration(milliseconds: 125));
    expect(done, isTrue);
    expect(other, 0);
    // The overlay is gone: taps reach Home normally.
    await t.tap(find.byKey(_other));
    expect(other, 1);
  });

  testWidgets('after a rebuild the intro does not play again', (t) async {
    var done = false, other = 0;
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => JungleDawnIntro(
          mode: IntroMode.full,
          playKey: _play,
          alreadyPlayed: true,
          onDone: () => done = true,
          child: child!,
        ),
        home: Scaffold(
          body: TextButton(key: _other, onPressed: () => other++, child: const Text('other')),
        ),
      ),
    );
    await t.pump();
    // No overlay: the first tap reaches Home, and onDone is not called again.
    await t.tap(find.byKey(_other));
    expect(other, 1);
    expect(done, isFalse);
  });

  // Full mode (2,620 ms) needs its pictures ready: see mainFull.
  testWidgets('short and fade modes last 450 and 150 ms', (t) async {
    for (final (mode, ms) in [(IntroMode.short, 450), (IntroMode.fade, 150)]) {
      var done = false;
      await t.pumpWidget(_app(mode: mode, onPlay: () {}, onOther: () {}, onDone: () => done = true));
      await t.pump(Duration(milliseconds: ms - 20));
      expect(done, isFalse, reason: '$mode');
      await t.pump(const Duration(milliseconds: 40));
      expect(done, isTrue, reason: '$mode');
      await t.pumpWidget(const SizedBox());
    }
  });
}

/// Full mode with its pictures ready, over a Home-like page with a Pip spot.
Future<void> _full(WidgetTester t, {required VoidCallback onDone}) async {
  await t.pumpWidget(const SizedBox());
  await t.runAsync(() async {
    final ctx = t.element(find.byType(SizedBox));
    for (final f in Directory('assets/images/hero/splash').listSync().whereType<File>()) {
      await precacheImage(AssetImage(f.path.replaceAll(r'\', '/')), ctx);
    }
  });
  await t.pumpWidget(
    MaterialApp(
      builder: (c, child) => JungleDawnIntro(mode: IntroMode.full, playKey: _play, onDone: onDone, child: child!),
      home: Scaffold(
        body: Stack(
          children: [
            const Positioned(
              left: 100,
              top: 300,
              child: IntroEntrance(
                track: IntroTrack.pip,
                child: KeyedSubtree(key: kIntroPipKey, child: SizedBox(width: 120, height: 132)),
              ),
            ),
            Positioned(
              left: 80,
              top: 600,
              child: IntroEntrance(
                track: IntroTrack.button,
                child: TextButton(key: _play, onPressed: () {}, child: const Text('Play')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

double _opacityAbove(WidgetTester t, Key key) {
  var o = 1.0;
  for (final e in find.ancestor(of: find.byKey(key), matching: find.byType(Opacity)).evaluate()) {
    o *= (e.widget as Opacity).opacity;
  }
  return o;
}

void mainFull() {
  testWidgets('full intro lasts 2,620 ms; Home parts wait, then show', (t) async {
    var done = false;
    await _full(t, onDone: () => done = true);
    await t.pump(); // the clock starts on the first frame
    await t.pump(const Duration(milliseconds: 1000));
    expect(_opacityAbove(t, kIntroPipKey), 0);
    expect(_opacityAbove(t, _play), 0);
    await t.pump(const Duration(milliseconds: 1580));
    expect(done, isFalse);
    expect(_opacityAbove(t, _play), 1);
    await t.pump(const Duration(milliseconds: 60));
    expect(done, isTrue);
    expect(_opacityAbove(t, kIntroPipKey), 1);
  });

  testWidgets('the name is read once, not letter by letter', (t) async {
    await _full(t, onDone: () {});
    await t.pump();
    await t.pump(const Duration(milliseconds: 1600));
    expect(find.bySemanticsLabel('Snakes Slither'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });
}
