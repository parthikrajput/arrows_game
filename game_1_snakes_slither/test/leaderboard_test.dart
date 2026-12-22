import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:snakes_slither/contracts/app_keys.dart';
import 'package:snakes_slither/l10n/app_localizations.dart';
import 'package:snakes_slither/models/leaderboard_entry.dart';
import 'package:snakes_slither/services/leaderboard_service.dart';
import 'package:snakes_slither/ui/screens/leaderboards_screen.dart';
import 'package:snakes_slither/ui/theme/tokens.dart';

void main() {
  group('LeaderboardEntry', () {
    test('fromJson clamps values, falls back on empty name and invalid color', () {
      final entry = LeaderboardEntry.fromJson('u1', {
        'playerName': '   ',
        'snakeColor': 'neon',
        'highestLevel': -5,
        'totalStars': 123,
        'streakDays': 9.8,
      }, isCurrentUser: true);

      expect(entry.uid, 'u1');
      expect(entry.playerName, 'Jungle Explorer');
      expect(entry.snakeColor, 'green');
      expect(entry.resolvedSnakeColor, SnakeColor.green);
      expect(entry.highestLevel, 0);
      expect(entry.totalStars, 123);
      expect(entry.streakDays, 9);
      expect(entry.isCurrentUser, isTrue);
    });

    test('toJson clamps long names to 32 chars and maps primaryValue', () {
      final entry = LeaderboardEntry(
        uid: 'u2',
        playerName: 'A' * 40,
        snakeColor: 'purple',
        highestLevel: 42,
        totalStars: 110,
        streakDays: 7,
      );
      final json = entry.toJson();
      expect((json['playerName'] as String).length, 32);
      expect(json['snakeColor'], 'purple');
      expect(entry.primaryValue(LeaderboardTab.highestLevel), 42);
      expect(entry.primaryValue(LeaderboardTab.totalStars), 110);
      expect(entry.primaryValue(LeaderboardTab.streakDays), 7);
    });
  });

  group('LeaderboardService helpers', () {
    test('sortField maps tabs to Firestore fields', () {
      expect(LeaderboardService.sortField(LeaderboardTab.highestLevel), 'highestLevel');
      expect(LeaderboardService.sortField(LeaderboardTab.totalStars), 'totalStars');
      expect(LeaderboardService.sortField(LeaderboardTab.streakDays), 'streakDays');
    });

    test('findRankInTop50 returns 1-based rank or null when outside', () {
      const entries = [
        LeaderboardEntry(uid: 'a', playerName: 'Alpha'),
        LeaderboardEntry(uid: 'b', playerName: 'Beta'),
        LeaderboardEntry(uid: 'c', playerName: 'Gamma'),
      ];
      expect(LeaderboardService.findRankInTop50(entries, 'b'), 2);
      expect(LeaderboardService.findRankInTop50(entries, 'missing'), isNull);
      expect(LeaderboardService.findRankInTop50(entries, null), isNull);
    });
  });

  group('LeaderboardsScreen widget', () {
    Widget wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

    testWidgets('renders Top 3 Podium, #4 row, and sticky Your Rank card', (t) async {
      await t.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => t.binding.setSurfaceSize(null));

      const entries = [
        LeaderboardEntry(uid: '1', playerName: 'Alpha', highestLevel: 300, totalStars: 800, streakDays: 30),
        LeaderboardEntry(uid: '2', playerName: 'Beta', highestLevel: 250, totalStars: 650, streakDays: 25),
        LeaderboardEntry(uid: '3', playerName: 'Gamma', highestLevel: 200, totalStars: 500, streakDays: 20),
        LeaderboardEntry(uid: '4', playerName: 'Delta', highestLevel: 150, totalStars: 400, streakDays: 15),
      ];

      await t.pumpWidget(wrap(LeaderboardsScreen(
        highestLevel: 12,
        totalStars: 31,
        streakDays: 4,
        online: false,
        onOpenBoard: (_) {},
        onBack: () {},
        entries: entries,
        currentUserRank: 24,
      )));
      await t.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('#4'), findsOneWidget);
      expect(find.text('Delta'), findsOneWidget);
      expect(find.text('#24'), findsOneWidget);
      expect(find.text('Your Rank'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);

      await t.tap(find.byKey(AppKeys.leaderboardTab('stars')));
      await t.pumpAndSettle();
      expect(find.text('31'), findsOneWidget);

      await t.tap(find.byKey(AppKeys.leaderboardTab('streak')));
      await t.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('shows Retry on fetch error and recovers when retried', (t) async {
      await t.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => t.binding.setSurfaceSize(null));

      var calls = 0;
      await t.pumpWidget(wrap(LeaderboardsScreen(
        highestLevel: 10,
        totalStars: 25,
        streakDays: 3,
        online: false,
        onOpenBoard: (_) {},
        onBack: () {},
        onFetch: (tab, myVal) async {
          calls++;
          if (calls == 1) throw Exception('offline');
          return const LeaderboardFetchResult(
            top50: [
              LeaderboardEntry(uid: '1', playerName: 'CloudTop', highestLevel: 400),
            ],
            userRank: 18,
          );
        },
      )));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));

      expect(find.text('Unable to load global leaderboard.'), findsOneWidget);
      expect(find.byKey(AppKeys.leaderboardsSignIn), findsOneWidget);

      await t.tap(find.byKey(AppKeys.leaderboardsSignIn));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));

      expect(find.text('CloudTop'), findsOneWidget);
      expect(find.text('#18'), findsOneWidget);
    });
  });
}
