import '../state/daily_cubit.dart' show DailyModifier;
import '../state/iap_cubit.dart' show IapMessage;
import '../state/rewards.dart' show WheelPrize;
import '../state/streak_cubit.dart' show TrophyTier;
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

  String trophyName(TrophyTier t) => switch (t) {
    TrophyTier.bronze => trophyBronze,
    TrophyTier.silver => trophySilver,
    TrophyTier.gold => trophyGold,
    TrophyTier.platinum => trophyPlatinum,
    TrophyTier.diamond => trophyDiamond,
  };

  /// Wheel slice text: the coin amount, or the booster's short name.
  String wheelPrize(WheelPrize p) => switch (p.booster) {
    null => p.label,
    final b => switch (b.name) {
      'hint' => wheelHint,
      'shield' => wheelShield,
      _ => wheelHammer,
    },
  };

  String? storeMessage(IapMessage? m) => switch (m) {
    null => null,
    IapMessage.failed => purchaseFailed,
    IapMessage.restored => purchasesRestored,
    IapMessage.restoreFailed => restoreFailed,
    IapMessage.waiting => waitingStore,
    IapMessage.pendingVerify => purchasePending,
    IapMessage.unverified => purchaseUnverified,
    IapMessage.thanks => thankYou,
    IapMessage.nothingToRestore => nothingToRestore,
  };
}
