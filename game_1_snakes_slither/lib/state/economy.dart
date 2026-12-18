import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../services/remote_config.dart';

/// Economy numbers. Launch defaults live in [RemoteValues.defaults];
/// Remote Config can change them.
class Economy {
  const Economy._();

  /// Fixed: a fresh install always starts the same, even before any fetch.
  static const startingCoins = 200;

  static int get threeStarBonus => RemoteValues.i('coins_first_3star');

  static int clearCoins(LevelTag tag) => switch (tag) {
    LevelTag.easy => RemoteValues.i('coins_clear_easy'),
    LevelTag.normal => RemoteValues.i('coins_clear_normal'),
    LevelTag.hard => RemoteValues.i('coins_clear_hard'),
    LevelTag.finale => RemoteValues.i('coins_clear_finale'),
  };

  static const unlockLevel = {Booster.hint: 3, Booster.shield: 15, Booster.hammer: 25};

  /// Free grant given the first time the unlock level starts (booster tutorial).
  static const tutorialGrant = {Booster.hint: 3, Booster.shield: 1, Booster.hammer: 1};

  static Map<Booster, int> get singlePrice => {
    Booster.hint: RemoteValues.i('price_hint_1'),
    Booster.shield: RemoteValues.i('price_shield_1'),
    Booster.hammer: RemoteValues.i('price_hammer_1'),
  };

  static Map<Booster, int> get packPrice => {
    Booster.hint: RemoteValues.i('price_hint_3'),
    Booster.shield: RemoteValues.i('price_shield_3'),
    Booster.hammer: RemoteValues.i('price_hammer_3'),
  };

  static int get dailyClearCoins => RemoteValues.i('daily_clear_coins');
  static int get streakSaverCoins => RemoteValues.i('streak_saver_coins');

  /// Only test boards 1–5 exist right now, so Shield (L15) and Hammer (L25)
  /// could never be tried. Debug builds unlock everything for testing.
  static bool get unlockAllBoosters => kDebugMode;

  static bool isUnlocked(Booster b, int level) => level >= unlockLevel[b]!;
}
