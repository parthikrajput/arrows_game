import '../state/daily_cubit.dart' show DailyModifier;
import '../state/rewards.dart' show WheelPrize;
import '../ui/l10n.dart';

export '../ui/l10n.dart';

/// Player-facing names for values the game state keeps in English (they also
/// go to logs and analytics, so the state itself stays language-free).
extension L10nLogic on AppLocalizations {
  String modifierName(DailyModifier m) => switch (m) {
    DailyModifier.classic => modClassic,
    DailyModifier.parMoves => modParMoves,
    DailyModifier.oneHeart => modOneHeart,
    DailyModifier.fogDay => modFogDay,
    DailyModifier.keyHunt => modKeyHunt,
    DailyModifier.bigBoard => modBigBoard,
    DailyModifier.miniBoss => modMiniBoss,
  };

  String modifierDescription(DailyModifier m) => switch (m) {
    DailyModifier.classic => modClassicDesc,
    DailyModifier.parMoves => modParMovesDesc,
    DailyModifier.oneHeart => modOneHeartDesc,
    DailyModifier.fogDay => modFogDayDesc,
    DailyModifier.keyHunt => modKeyHuntDesc,
    DailyModifier.bigBoard => modBigBoardDesc,
    DailyModifier.miniBoss => modMiniBossDesc,
  };

  /// [weekday] as in [DateTime.weekday]: 1 = Monday.
  String weekdayName(int weekday) =>
      [monday, tuesday, wednesday, thursday, friday, saturday, sunday][(weekday - 1) % 7];

  /// Wheel slice text: the coin amount, or the booster's short name.
  String wheelPrize(WheelPrize p) => switch (p.booster) {
    null => p.label,
    final b => switch (b.name) {
      'hint' => wheelHint,
      'shield' => wheelShield,
      _ => wheelHammer,
    },
  };

  /// Store messages come from the purchase cubit in English; unknown ones
  /// are shown as they are.
  String? storeMessage(String? english) => switch (english) {
    null => null,
    'Purchase failed. Please try again.' => purchaseFailed,
    'Purchases restored' => purchasesRestored,
    'Could not restore purchases. Check your connection.' => restoreFailed,
    'Waiting for the store…' => waitingStore,
    'Your purchase will arrive once it is verified.' => purchasePending,
    'This purchase could not be verified.' => purchaseUnverified,
    'Thank you!' => thankYou,
    final other => other,
  };
}
