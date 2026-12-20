import 'package:flutter/widgets.dart';

import '../contracts/view_models.dart' show Booster;
import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

final _english = lookupAppLocalizations(const Locale('en'));

extension L10nContext on BuildContext {
  /// Screen texts in the player's language. Widget tests pump screens without
  /// the app's delegates, so English stands in rather than crashing.
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _english;
}

extension L10nHelpers on AppLocalizations {
  /// Line above the board on levels that bring a new obstacle.
  String? boardTip(int level) => switch (level) {
    31 => boardTip31,
    41 => boardTip41,
    61 => boardTip61,
    81 => boardTip81,
    91 => boardTip91,
    101 => boardTip101,
    131 => boardTip131,
    161 => boardTip161,
    191 => boardTip191,
    251 => boardTip251,
    261 => boardTip261,
    291 => boardTip291,
    321 => boardTip321,
    341 => boardTip341,
    351 => boardTip351,
    401 => boardTip401,
    491 => boardTip491,
    500 => boardTip500,
    _ => null,
  };

  String boosterName(Booster b) => switch (b) {
    Booster.hint => boosterHint,
    Booster.shield => boosterShield,
    Booster.hammer => boosterHammer,
  };

  String boosterShort(Booster b) => switch (b) {
    Booster.hint => boosterHintShort,
    Booster.shield => boosterShieldShort,
    Booster.hammer => boosterHammerShort,
  };

  /// Biome names are kept in English in the level map tables (they also feed
  /// logs), so the display name is looked up from the English one.
  String biome(String english) => switch (english) {
    "Pip's Backyard" => biomeBackyard,
    'Garden Meadow' => biomeMeadow,
    'Bamboo Grove' => biomeBamboo,
    'Mango Orchard' => biomeMango,
    'Misty Swamp' => biomeSwamp,
    'Moonlit Jungle' => biomeMoonlit,
    _ => english,
  };

  /// "Level 12 · Moves 30" badge on Pause and Failed.
  String levelMovesBadge(int level, int? moves) =>
      moves == null ? levelN(level) : '${levelN(level)} · ${movesN(moves)}';

  /// Translated name and rule of a mechanic, or null for an unknown id.
  (String, String)? mechanic(String type) => switch (type) {
    'M001' => (m001Name, m001Rule),
    'M002' => (m002Name, m002Rule),
    'M003' => (m003Name, m003Rule),
    'M004' => (m004Name, m004Rule),
    'M005' => (m005Name, m005Rule),
    'M006' => (m006Name, m006Rule),
    'M007' => (m007Name, m007Rule),
    'M008' => (m008Name, m008Rule),
    'M009' => (m009Name, m009Rule),
    'M010' => (m010Name, m010Rule),
    'M011' => (m011Name, m011Rule),
    'M012' => (m012Name, m012Rule),
    'M013' => (m013Name, m013Rule),
    'M014' => (m014Name, m014Rule),
    'M015' => (m015Name, m015Rule),
    'M016' => (m016Name, m016Rule),
    'M017' => (m017Name, m017Rule),
    'M018' => (m018Name, m018Rule),
    'M019' => (m019Name, m019Rule),
    'M020' => (m020Name, m020Rule),
    'M021' => (m021Name, m021Rule),
    'M022' => (m022Name, m022Rule),
    'M023' => (m023Name, m023Rule),
    'M024' => (m024Name, m024Rule),
    'M025' => (m025Name, m025Rule),
    'M026' => (m026Name, m026Rule),
    'M027' => (m027Name, m027Rule),
    'M028' => (m028Name, m028Rule),
    'M029' => (m029Name, m029Rule),
    'M030' => (m030Name, m030Rule),
    'M031' => (m031Name, m031Rule),
    'M032' => (m032Name, m032Rule),
    'M033' => (m033Name, m033Rule),
    'M034' => (m034Name, m034Rule),
    'M035' => (m035Name, m035Rule),
    'M036' => (m036Name, m036Rule),
    'M037' => (m037Name, m037Rule),
    'M038' => (m038Name, m038Rule),
    'M039' => (m039Name, m039Rule),
    'M040' => (m040Name, m040Rule),
    'M041' => (m041Name, m041Rule),
    'M042' => (m042Name, m042Rule),
    'M043' => (m043Name, m043Rule),
    'M044' => (m044Name, m044Rule),
    'M045' => (m045Name, m045Rule),
    'M046' => (m046Name, m046Rule),
    'M047' => (m047Name, m047Rule),
    'M048' => (m048Name, m048Rule),
    'M049' => (m049Name, m049Rule),
    _ => null,
  };

  /// The two heart notes the mechanic cards use.
  String? heartNote(String? english) => switch (english) {
    null => null,
    'Counter at 0 = −1 heart berry' => heartCounter,
    _ => heartBonk,
  };

  /// Translated title and body of an FTUE tip, or null for an unknown id.
  (String, String)? tip(String id) => switch (id) {
    '1_tap_to_slither' => (tip1TapTitle, tip1TapBody),
    '2_bonk' => (tip2BonkTitle, tip2BonkBody),
    '2_order_matters' => (tip2OrderTitle, tip2OrderBody),
    '3_hint' => (tip3HintTitle, tip3HintBody),
    '4_hearts' => (tip4HeartsTitle, tip4HeartsBody),
    '5_preview' => (tip5PreviewTitle, tip5PreviewBody),
    '6_tap_anywhere' => (tip6AnywhereTitle, tip6AnywhereBody),
    '7_moves' => (tip7MovesTitle, tip7MovesBody),
    '8_curved_path' => (tip8CurvyTitle, tip8CurvyBody),
    '9_think_ahead' => (tip9AheadTitle, tip9AheadBody),
    '10_gift_basket' => (tip10GiftTitle, tip10GiftBody),
    'b_shield' => (tipShieldTitle, tipShieldBody),
    'b_hammer' => (tipHammerTitle, tipHammerBody),
    _ => null,
  };

  /// Level Failed tips, in the same order as the English list the game rotates.
  List<String> get failTips => [failTip1, failTip2, failTip3, failTip4, failTip5, failTip6];
}
