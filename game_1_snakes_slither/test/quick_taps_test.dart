// The real board under real fingers: slides overlap, two thumbs both count,
// and a tap beside a snake or on the frame still reaches it.
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snakes_slither/contracts/view_models.dart';
import 'package:snakes_slither/data/save_store.dart';
import 'package:snakes_slither/features/gameplay/board_geometry.dart';
import 'package:snakes_slither/features/gameplay/board_input.dart';
import 'package:snakes_slither/features/gameplay/game_bloc.dart';
import 'package:snakes_slither/services/ads_service.dart';
import 'package:snakes_slither/services/perf/perf.dart';
import 'package:snakes_slither/services/time_guard.dart';
import 'package:snakes_slither/state/ads_cubit.dart';
import 'package:snakes_slither/state/progress_cubit.dart';
import 'package:snakes_slither/state/settings_cubit.dart';
import 'package:snakes_slither/state/tutorial_cubit.dart';
import 'package:snakes_slither/state/wallet_cubit.dart';
import 'package:snakes_slither/ui/board/board_canvas.dart';

import 'helpers.dart';

void main() {
  late SaveStore store;
  late GameBloc bloc;

  setUp(() async {
    GameBloc.useIsolateForHint = false;
    store = await SaveStore.at(Directory.systemTemp.createTempSync('taps').path);
  });

  Future<BoardGeometry> open(WidgetTester t, int level) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    bloc = GameBloc(
      level: testLevels().load(level),
      wallet: WalletCubit(store),
      progress: ProgressCubit(store),
      ads: AdsCubit(store, FakeAdsService(), TimeGuard(store, SystemClock())),
      hasNextLevel: true,
    );
    addTearDown(bloc.close);
    await t.pumpWidget(
      MaterialApp(
        home: RepositoryProvider(
          create: (_) => PerfSettings(store),
          child: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: bloc),
              BlocProvider(create: (_) => SettingsCubit(store)),
              BlocProvider(create: (_) => TutorialCubit(store)),
            ],
            child: const BoardInput(),
          ),
        ),
      ),
    );
    await t.pump();
    final b = bloc.state.attempt.board;
    return BoardGeometry.fit(columns: b.width, rows: b.height, avail: const Size(360, 640));
  }

  Offset origin(WidgetTester t) => t.getTopLeft(find.byType(BoardCanvas));
  Offset on(WidgetTester t, BoardGeometry g, int snake) =>
      origin(t) + g.centerOf(bloc.state.tapBoard.snakes[snake]!.head);

  testWidgets('the next snake starts at once and both slide together', (t) async {
    final g = await open(t, 2);
    await t.tapAt(on(t, g, 1));
    await t.pump(const Duration(milliseconds: 60));
    await t.pump(const Duration(milliseconds: 60));
    final first = bloc.state.motion!.id;
    await t.tapAt(on(t, g, 0));
    await t.pump();
    expect(bloc.state.motion!.snake.id, 0);
    expect(bloc.state.motion!.kind, MotionKind.exit);
    expect(bloc.state.trailing.single.id, first);

    // The first one keeps its own clock and ends before the second.
    final painter = t
        .widgetList<CustomPaint>(find.descendant(of: find.byType(BoardCanvas), matching: find.byType(CustomPaint)))
        .map((p) => p.painter)
        .whereType<BoardPainter>()
        .single;
    expect(painter.trailing.single.t, greaterThan(painter.t));

    await t.tapAt(on(t, g, 2));
    await t.pump();
    expect(bloc.state.trailing.length, 2);
    for (var i = 0; i < 80; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(bloc.state.status, GameStatus.won);
    expect(bloc.state.attempt.hearts, 3);
    expect(t.takeException(), isNull);
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'a still board costs no frames');
  });

  testWidgets('two thumbs down together are two taps', (t) async {
    final g = await open(t, 2);
    final a = await t.startGesture(on(t, g, 1), pointer: 1);
    final b = await t.startGesture(on(t, g, 2), pointer: 2);
    await t.pump(const Duration(milliseconds: 40));
    await a.up();
    await b.up();
    await t.pump();
    expect([...bloc.state.trailing, bloc.state.motion!].map((m) => m.snake.id), [1, 2]);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a tap on the frame beside the board reaches the edge snake', (t) async {
    // Any level with a snake lying on the left edge.
    final n = [for (var i = 1; i <= 60; i++) i].firstWhere((i) {
      final b = testLevels().load(i).board;
      return b.obstacles.isEmpty && b.snakes.values.any((s) => s.body.any((c) => c.x == 0));
    });
    final g = await open(t, n);
    final s = bloc.state.attempt.board.snakes.values.firstWhere((s) => s.body.any((c) => c.x == 0));
    final Cell c = s.body.firstWhere((c) => c.x == 0);
    await t.tapAt(origin(t) + g.centerOf(c) - Offset(g.cell / 2 + 8, 0));
    await t.pump();
    expect(bloc.state.motion?.snake.id, s.id);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('holding a snake still previews it and is never a tap', (t) async {
    final g = await open(t, 2);
    final f = await t.startGesture(on(t, g, 1));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump();
    expect(bloc.state.preview?.snakeId, 1);
    await f.up();
    await t.pump();
    expect((bloc.state.preview, bloc.state.motion), (null, null));
  });
}
