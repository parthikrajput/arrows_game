import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/state/review_cubit.dart';
import 'package:snakes_slither/ui/popups/review_popup.dart';

void main() {
  late SaveStore store;
  setUp(() async {
    store = await SaveStore.at(Directory.systemTemp.createTempSync('review').path);
  });

  void play(ReviewCubit c, int n) {
    for (var i = 0; i < n; i++) {
      c.recordLevelPlayed();
    }
  }

  test('first asks after 5 levels played', () {
    final c = ReviewCubit(store, allowed: () => true);
    play(c, 4);
    expect(c.state.due, isFalse);
    play(c, 1);
    expect(c.state.due, isTrue);
  });

  test('closing without a review asks again every 10 more levels', () {
    final c = ReviewCubit(store, allowed: () => true);
    play(c, 5);
    c.dismissed();
    expect(c.state.due, isFalse);
    play(c, 9);
    expect(c.state.due, isFalse);
    play(c, 1); // 15
    expect(c.state.due, isTrue);
    c.dismissed();
    play(c, 10); // 25
    expect(c.state.due, isTrue);
  });

  test('a late close counts from where the player is', () {
    final c = ReviewCubit(store, allowed: () => true);
    play(c, 7); // popup was due at 5 but first shown now
    c.dismissed();
    play(c, 9);
    expect(c.state.due, isFalse);
    play(c, 1); // 17
    expect(c.state.due, isTrue);
  });

  test('after a review is sent it is never asked again', () async {
    final c = ReviewCubit(store, allowed: () => true);
    play(c, 5);
    await c.submit(rating: 4, comment: '  Fun!  ', level: 5, locale: 'en');
    expect(c.state.submitted, isTrue);
    play(c, 100);
    expect(c.state.due, isFalse);
    c.dismissed();
    expect(c.state.due, isFalse);
  });

  test('state survives a restart', () async {
    final c = ReviewCubit(store, allowed: () => true);
    play(c, 6);
    c.dismissed();
    await c.close();
    final again = ReviewCubit(store, allowed: () => true);
    expect(again.state.levelsPlayed, 6);
    expect(again.state.nextPromptAt, 16);
    await again.submit(rating: 5, comment: '', level: 6, locale: 'gu');
    await again.close();
    expect(ReviewCubit(store, allowed: () => true).state.submitted, isTrue);
  });

  test('an offline review is kept and sent on a later launch', () async {
    final sent = <ReviewDraft>[];
    var online = false;
    Future<bool> upload(ReviewDraft d) async {
      if (!online) return false;
      sent.add(d);
      return true;
    }

    final c = ReviewCubit(store, allowed: () => true, upload: upload);
    play(c, 5);
    await c.submit(rating: 9, comment: 'x' * 900, level: 5, locale: 'hi');
    expect(c.state.pending, isNotNull);
    expect(c.state.pending!.rating, 5);
    expect(c.state.pending!.comment.length, ReviewCubit.maxCommentLength);
    await c.close();

    online = true;
    final later = ReviewCubit(store, allowed: () => true, upload: upload);
    expect(later.state.pending, isNotNull);
    await later.retryPending();
    expect(sent, hasLength(1));
    expect(sent.single.locale, 'hi');
    expect(later.state.pending, isNull);
    expect(later.state.submitted, isTrue);
  });

  test('a child is never asked and nothing is sent', () async {
    final sent = <ReviewDraft>[];
    final c = ReviewCubit(
      store,
      allowed: () => false,
      upload: (d) async {
        sent.add(d);
        return true;
      },
    );
    play(c, 5);
    expect(c.state.due, isTrue);
    expect(c.due, isFalse);
    await c.submit(rating: 5, comment: 'my name is', level: 5, locale: 'en');
    expect((sent.length, c.state.pending, c.state.submitted), (0, null, false));
  });

  test("a child's review waiting from an older version is dropped, not sent", () async {
    final old = ReviewCubit(store, allowed: () => true, upload: (_) async => false);
    await old.submit(rating: 5, comment: 'my name is', level: 5, locale: 'en');
    expect(old.state.pending, isNotNull);
    await old.close();

    var calls = 0;
    final c = ReviewCubit(
      store,
      allowed: () => false,
      upload: (_) async {
        calls++;
        return true;
      },
    );
    await c.retryPending();
    expect((calls, c.state.pending), (0, null));
    expect(store.read('review')?['pending'], isNull);
  });

  test('analytics: shown, dismiss, submit', () async {
    final events = <String>[];
    final c = ReviewCubit(store, allowed: () => true)..onTrack = (name, _) => events.add(name);
    play(c, 5);
    c.shown();
    c.dismissed();
    await c.submit(rating: 3, comment: '', level: 9, locale: 'en');
    expect(events, ['review_prompt', 'review_dismiss', 'review_submit']);
  });

  group('popup', () {
    Future<void> pump(WidgetTester t, Widget w) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      t.view.physicalSize = const Size(360 * 3, 740 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: w)));
      await t.pumpAndSettle();
    }

    testWidgets('send needs a star; then thanks and done', (t) async {
      (int, String)? got;
      var done = false;
      await pump(t, ReviewPopup(onSubmit: (r, c) => got = (r, c), onNotNow: () {}, onDone: () => done = true));
      await t.tap(find.byKey(AppKeys.reviewSubmit));
      await t.pumpAndSettle();
      expect(got, isNull);

      await t.tap(find.byKey(AppKeys.reviewStar(4)));
      await t.enterText(find.byKey(AppKeys.reviewComment), 'Nice puzzles');
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(AppKeys.reviewSubmit));
      await t.tap(find.byKey(AppKeys.reviewSubmit));
      await t.pumpAndSettle();
      expect(got, (4, 'Nice puzzles'));
      expect(find.byKey(AppKeys.reviewDone), findsOneWidget);

      await t.tap(find.byKey(AppKeys.reviewDone));
      expect(done, isTrue);
    });

    testWidgets('not now closes without a review', (t) async {
      var closed = false;
      var sent = false;
      await pump(t, ReviewPopup(onSubmit: (_, _) => sent = true, onNotNow: () => closed = true, onDone: () {}));
      await t.ensureVisible(find.byKey(AppKeys.reviewNotNow));
      await t.tap(find.byKey(AppKeys.reviewNotNow));
      expect(closed, isTrue);
      expect(sent, isFalse);
    });
  });
}
