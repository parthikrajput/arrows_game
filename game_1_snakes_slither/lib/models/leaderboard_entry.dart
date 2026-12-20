import 'package:puzzle_core/puzzle_core.dart' show SnakeColor;

/// Tabs available on the global Leaderboard screen.
enum LeaderboardTab {
  highestLevel,
  totalStars,
  streakDays,
}

/// Public leaderboard row representing a single player's ranking data.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.playerName,
    this.snakeColor = 'green',
    this.highestLevel = 0,
    this.totalStars = 0,
    this.streakDays = 0,
    this.isCurrentUser = false,
  });

  static const List<String> validSnakeColors = [
    'green',
    'red',
    'blue',
    'yellow',
    'purple',
  ];

  final String uid;
  final String playerName;
  final String snakeColor;
  final int highestLevel;
  final int totalStars;
  final int streakDays;
  final bool isCurrentUser;

  int primaryValue(LeaderboardTab tab) => switch (tab) {
    LeaderboardTab.highestLevel => highestLevel,
    LeaderboardTab.totalStars => totalStars,
    LeaderboardTab.streakDays => streakDays,
  };

  SnakeColor get resolvedSnakeColor => switch (snakeColor) {
    'red' => SnakeColor.red,
    'blue' => SnakeColor.blue,
    'yellow' => SnakeColor.yellow,
    'purple' => SnakeColor.purple,
    _ => SnakeColor.green,
  };

  Map<String, dynamic> toJson() => {
    'playerName': playerName.trim().isEmpty ? 'Jungle Explorer' : _clampName(playerName),
    'snakeColor': validSnakeColors.contains(snakeColor) ? snakeColor : 'green',
    'highestLevel': highestLevel < 0 ? 0 : highestLevel,
    'totalStars': totalStars < 0 ? 0 : totalStars,
    'streakDays': streakDays < 0 ? 0 : streakDays,
  };

  factory LeaderboardEntry.fromJson(
    String uid,
    Map<String, dynamic> json, {
    bool isCurrentUser = false,
  }) {
    int readInt(String key) {
      final v = json[key];
      return v is num ? v.toInt().clamp(0, 1 << 30) : 0;
    }

    final rawName = json['playerName'];
    final name = rawName is String && rawName.trim().isNotEmpty
        ? _clampName(rawName)
        : 'Jungle Explorer';

    final rawColor = json['snakeColor'];
    final color = rawColor is String && validSnakeColors.contains(rawColor)
        ? rawColor
        : 'green';

    return LeaderboardEntry(
      uid: uid,
      playerName: name,
      snakeColor: color,
      highestLevel: readInt('highestLevel'),
      totalStars: readInt('totalStars'),
      streakDays: readInt('streakDays'),
      isCurrentUser: isCurrentUser,
    );
  }

  static String _clampName(String raw) {
    final trimmed = raw.trim();
    return trimmed.length > 32 ? trimmed.substring(0, 32) : trimmed;
  }
}

/// Name and colour for a player who hasn't picked any: stable per account
/// and different between players, so the board isn't a list of identical
/// names. Built from the account id only (no personal data).
({String name, String color}) defaultIdentityFor(String uid) {
  var h = 0;
  for (final c in uid.codeUnits) {
    h = (h * 31 + c) & 0x7FFFFFFF;
  }
  final tag = uid.replaceAll(RegExp('[^A-Za-z0-9]'), '');
  final short = (tag.length >= 4 ? tag.substring(0, 4) : tag.padRight(4, '0')).toUpperCase();
  return (
    name: 'Explorer $short',
    color: LeaderboardEntry.validSnakeColors[h % LeaderboardEntry.validSnakeColors.length],
  );
}

/// Top 50 rows of one leaderboard tab and the current player's rank.
class LeaderboardFetchResult {
  const LeaderboardFetchResult({
    required this.top50,
    this.userRank,
  });

  final List<LeaderboardEntry> top50;
  final int? userRank;
}
