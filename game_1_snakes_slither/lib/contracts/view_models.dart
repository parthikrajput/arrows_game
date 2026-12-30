// SHARED CONTRACT between the logic agent and the UI agent (see AGENTS.md).
// Screens receive these plain, read-only objects plus callbacks, and never
// talk to blocs or services directly. Owner: Claude. UI side requests changes
// through handoff/CHANGE_REQUESTS.md instead of editing this file.
import 'package:equatable/equatable.dart';
import 'package:puzzle_core/puzzle_core.dart';

export 'package:puzzle_core/puzzle_core.dart'
    show
        Booster,
        BoardState,
        Cell,
        Dir,
        LaneTrace,
        Obstacle,
        Rock,
        Snake,
        SnakeColor,
        SnakeLane,
        SnakeMarks,
        SnakeSkin;

class HomeData extends Equatable {
  const HomeData({
    required this.coins,
    required this.nextLevel,
    required this.allCleared,
    this.wheelUnlocked = false,
    this.freeSpinReady = false,
    this.vipActive = false,
    this.dailyUnlocked = false,
    this.dailyTitle = '',
    this.dailyModifier = '',
    this.dailyStreak = 0,
    this.dailyCompleted = false,
  });
  final int coins;
  final int nextLevel;

  /// Show the Lucky Lily Wheel button (after clearing L10).
  final bool wheelUnlocked;

  /// Badge "1" on the wheel button.
  final bool freeSpinReady;

  /// Hide the VIP chip and banner space.
  final bool vipActive;

  /// Every available level is cleared (show "More levels soon").
  final bool allCleared;

  /// Daily Challenge unlocked (after clearing L15).
  final bool dailyUnlocked;
  final String dailyTitle;
  final String dailyModifier;
  final int dailyStreak;
  final bool dailyCompleted;

  @override
  List<Object?> get props => [
    coins,
    nextLevel,
    allCleared,
    wheelUnlocked,
    freeSpinReady,
    vipActive,
    dailyUnlocked,
    dailyTitle,
    dailyModifier,
    dailyStreak,
    dailyCompleted,
  ];
}

enum NodeState { locked, current, cleared }

class LevelNodeData extends Equatable {
  const LevelNodeData({
    required this.number,
    required this.state,
    required this.stars,
    required this.isHard,
    this.isIntro = false,
    this.parMoves = 0,
    this.difficulty = 0.0,
    this.mechanics = const [],
  });
  final int number;
  final NodeState state;

  /// Best stars 0..3 (0 when not cleared).
  final int stars;
  final bool isHard;

  /// Introduces a new mechanic: "NEW!" badge.
  final bool isIntro;

  /// Steps to solve the level.
  final int parMoves;

  /// Level difficulty rating.
  final double difficulty;

  /// Obstacle types present in this level.
  final List<String> mechanics;

  @override
  List<Object?> get props => [number, state, stars, isHard, isIntro, parMoves, difficulty, mechanics];
}

class HudData extends Equatable {
  const HudData({
    required this.level,
    required this.isHard,
    required this.hearts,
    required this.maxHearts,
    required this.shieldCharges,
    required this.moves,
    required this.coins,
    this.gemsLeft,
    this.mongooseHp,
    this.showHearts = true,
    this.highlightHearts = false,
    this.highlightMoves = false,
  });

  /// 0 on the Daily, which has no level number.
  final int level;
  final bool isHard;
  final int hearts;
  final int maxHearts;

  /// > 0 means Shield is active; draw the shell overlay with this number.
  final int shieldCharges;
  final int moves;
  final int coins;

  /// Jungle Gems still to collect; null when the level has none.
  final int? gemsLeft;

  /// Grumpy Mongoose HP; null when the level has no Mongoose.
  final int? mongooseHp;

  /// Hidden in the very first level (tap tutorial).
  final bool showHearts;

  /// A tutorial points at the hearts / the move counter.
  final bool highlightHearts;
  final bool highlightMoves;
  @override
  List<Object?> get props => [
    level,
    isHard,
    hearts,
    maxHearts,
    shieldCharges,
    moves,
    coins,
    gemsLeft,
    mongooseHp,
    showHearts,
    highlightHearts,
    highlightMoves,
  ];
}

class BoosterButtonData extends Equatable {
  const BoosterButtonData({
    required this.booster,
    required this.count,
    required this.locked,
    required this.unlockLevel,
    required this.used,
    required this.cap,
    required this.enabled,
    required this.active,
    this.highlight = false,
  });
  final Booster booster;

  /// A tutorial points at this button: pulse a ring around it.
  final bool highlight;

  /// Inventory. 0 => tapping opens the mini shop.
  final int count;
  final bool locked;
  final int unlockLevel;
  final int used;
  final int cap;

  /// False while a move animates or the cap is reached (show "used/cap").
  final bool enabled;

  /// Shield running, or Hammer target mode on.
  final bool active;

  bool get capReached => used >= cap;
  @override
  List<Object?> get props => [booster, count, locked, unlockLevel, used, cap, enabled, active, highlight];
}

/// exit / bump / locked as before; slide = snake moves to a new cell and
/// stays (Sticky Swamp Mud); action = no snake moves (lever, lilypad,
/// switch, stump, wake-up): pulse [obstacle] or [snake] briefly.
enum MotionKind { exit, bump, locked, slide, action }

/// One animation the board must play, then report back with [id].
class Motion extends Equatable {
  const Motion({
    required this.id,
    required this.kind,
    required this.snake,
    required this.lane,
    this.others = const [],
    this.obstacle,
    this.lockReason,
    this.board,
  });

  /// Unique per motion; pass back in onMotionDone.
  final int id;
  final MotionKind kind;

  /// The snake as it was before the move. For an obstacle tap this is a
  /// placeholder (id -1) and [obstacle] is set.
  final Snake snake;

  /// Exit: cells travelled before leaving (may bend or jump), then
  /// `lane.exitDir`. Bump: cells before the blocker (0 => nudge 0.25 cell)
  /// and `lane.blocker` to flash. `lane.fromTail`: the tail leads.
  final LaneTrace lane;

  /// Other snakes moving in the same Move (Twins, Pond Twins, Parade).
  final List<SnakeLane> others;

  /// Obstacle tapped (action motions).
  final Obstacle? obstacle;

  /// Mechanic type behind a locked tap, for the 600 ms lock icon.
  final String? lockReason;

  /// The board as it was before the move. The next tap may change the shown
  /// board while this motion still runs. Null: use the shown board.
  final BoardState? board;

  /// Every snake this motion animates.
  Iterable<int> get snakeIds => [if (snake.id >= 0) snake.id, for (final o in others) o.snake.id];
  @override
  List<Object?> get props => [id, kind, snake.id];
}

class PreviewData extends Equatable {
  const PreviewData({required this.snakeId, required this.lane});
  final int snakeId;

  /// Draw dotted line along lane.cells; green if lane.isClear, else red with ✕ on lane.blocker.
  final LaneTrace lane;
  @override
  List<Object?> get props => [snakeId, lane.cells, lane.blocker];
}

class BoardViewData extends Equatable {
  const BoardViewData({
    required this.board,
    required this.motion,
    required this.hintSnakeId,
    required this.preview,
    required this.hammerMode,
    required this.colourBlind,
    required this.reducedMotion,
    this.trailing = const [],
    this.hintObstacleId,
    this.litSnakeId,
    this.brightNights = false,
    this.lowQuality = false,
    this.guideSnakeId,
  });
  final BoardState board;
  final Motion? motion;

  /// Earlier moves that still finish on screen; [board] already has their
  /// result. Each one is reported with onMotionDone too.
  final List<Motion> trailing;

  /// Glow this snake (Glow Firefly Hint) until it changes to null.
  final int? hintSnakeId;

  /// Glow this obstacle instead when the next step is a lever, lilypad…
  final int? hintObstacleId;
  final PreviewData? preview;
  final bool hammerMode;
  final bool colourBlind;
  final bool reducedMotion;

  /// Jungle Night: the snake that moved last stays lit.
  final int? litSnakeId;

  /// Settings "Brighter nights": the night overlay is lighter.
  final bool brightNights;

  /// Low device tier or Battery Saver: no shake, fewer particles.
  final bool lowQuality;

  /// FTUE: draw the tutorial hand on this snake.
  final int? guideSnakeId;
  @override
  List<Object?> get props => [
    board,
    motion,
    trailing,
    hintSnakeId,
    hintObstacleId,
    preview,
    hammerMode,
    colourBlind,
    reducedMotion,
    litSnakeId,
    brightNights,
    lowQuality,
    guideSnakeId,
  ];
}

class SecondChanceData extends Equatable {
  const SecondChanceData({
    required this.adAvailable,
    required this.adUsedForLevel,
    required this.refillsLeft,
    required this.refillCost,
    required this.coins,
  });
  final bool adAvailable;

  /// Show "Used for this level" on the ad button.
  final bool adUsedForLevel;
  final int refillsLeft;
  final int refillCost;
  final int coins;
  bool get canWatchAd => adAvailable && !adUsedForLevel;
  bool get canRefill => refillsLeft > 0;
  @override
  List<Object?> get props => [adAvailable, adUsedForLevel, refillsLeft, refillCost, coins];
}

class LevelCompleteData extends Equatable {
  const LevelCompleteData({
    required this.level,
    required this.stars,
    required this.clearCoins,
    required this.starBonus,
    required this.canDouble,
    required this.doubled,
    required this.hasNext,
    this.gift,
    this.rushNext = false,
  });
  final int level;
  final int stars;

  /// A Golden Slither Rush follows this win (after the Gift Basket, if any).
  final bool rushNext;

  /// Jungle Gift Basket / Treasure Chest earned by this win (already granted).
  /// Shown after Next, before the next level.
  final GiftBasketData? gift;

  /// 0 on replay.
  final int clearCoins;

  /// +20 the first time this level reaches ★★★.
  final int starBonus;

  /// Show "Claim 2X" (first clear only, not yet claimed).
  final bool canDouble;
  final bool doubled;
  final bool hasNext;
  int get totalCoins => clearCoins * (doubled ? 2 : 1) + starBonus;

  LevelCompleteData copyWith({bool? canDouble, bool? doubled}) => LevelCompleteData(
    level: level,
    stars: stars,
    clearCoins: clearCoins,
    starBonus: starBonus,
    canDouble: canDouble ?? this.canDouble,
    doubled: doubled ?? this.doubled,
    hasNext: hasNext,
    gift: gift,
    rushNext: rushNext,
  );
  @override
  List<Object?> get props => [
    level,
    stars,
    clearCoins,
    starBonus,
    canDouble,
    doubled,
    hasNext,
    gift,
    rushNext,
  ];
}

class MiniShopData extends Equatable {
  const MiniShopData({
    required this.booster,
    required this.singlePrice,
    required this.packPrice,
    required this.coins,
  });
  final Booster booster;
  final int singlePrice;

  /// Price of the 3-pack.
  final int packPrice;
  final int coins;
  @override
  List<Object?> get props => [booster, singlePrice, packPrice, coins];
}

/// Settings row "Google Play Games" (cloud save). Null hides the row
/// (under 13, or the build has no Firebase / Play Games ids).
class CloudSaveData extends Equatable {
  const CloudSaveData({this.linked = false, this.busy = false, this.failed = false});
  final bool linked;
  final bool busy;

  /// The last link attempt did not finish.
  final bool failed;
  @override
  List<Object?> get props => [linked, busy, failed];
}

/// Level, stars and coins of one save, for the "which save to keep" choice.
class SaveSummaryData extends Equatable {
  const SaveSummaryData({required this.level, required this.stars, required this.coins});
  final int level;
  final int stars;
  final int coins;
  @override
  List<Object?> get props => [level, stars, coins];
}

class SettingsData extends Equatable {
  const SettingsData({
    required this.sound,
    required this.music,
    required this.haptics,
    required this.colourBlind,
    required this.reducedMotion,
    this.brightNights = false,
    this.batterySaver = false,
    this.shareDiagnostics = false,
  });
  final bool sound;
  final bool music;
  final bool haptics;
  final bool colourBlind;
  final bool reducedMotion;

  /// Jungle Night boards use a lighter overlay.
  final bool brightNights;

  /// Forces the Low quality profile (no shake, fewer particles).
  final bool batterySaver;

  /// Lets "Report a problem" attach the log; off by default.
  final bool shareDiagnostics;

  bool valueOf(SettingKey k) => switch (k) {
    SettingKey.sound => sound,
    SettingKey.music => music,
    SettingKey.haptics => haptics,
    SettingKey.colourBlind => colourBlind,
    SettingKey.reducedMotion => reducedMotion,
    SettingKey.brightNights => brightNights,
    SettingKey.batterySaver => batterySaver,
    SettingKey.shareDiagnostics => shareDiagnostics,
  };

  SettingsData toggled(SettingKey k) => SettingsData(
    sound: k == SettingKey.sound ? !sound : sound,
    music: k == SettingKey.music ? !music : music,
    haptics: k == SettingKey.haptics ? !haptics : haptics,
    colourBlind: k == SettingKey.colourBlind ? !colourBlind : colourBlind,
    reducedMotion: k == SettingKey.reducedMotion ? !reducedMotion : reducedMotion,
    brightNights: k == SettingKey.brightNights ? !brightNights : brightNights,
    batterySaver: k == SettingKey.batterySaver ? !batterySaver : batterySaver,
    shareDiagnostics: k == SettingKey.shareDiagnostics ? !shareDiagnostics : shareDiagnostics,
  );

  @override
  List<Object?> get props => [
    sound,
    music,
    haptics,
    colourBlind,
    reducedMotion,
    brightNights,
    batterySaver,
    shareDiagnostics,
  ];
}

enum SettingKey {
  sound,
  music,
  haptics,
  colourBlind,
  reducedMotion,
  brightNights,
  batterySaver,
  shareDiagnostics,
}

class GiftBasketData extends Equatable {
  const GiftBasketData({
    required this.level,
    required this.coins,
    required this.boosters,
    required this.isChest,
  });
  final int level;
  final int coins;
  final Map<Booster, int> boosters;

  /// L500 Jungle Treasure Chest instead of a basket (bigger, with a badge).
  final bool isChest;
  @override
  List<Object?> get props => [level, coins, boosters, isChest];
}

class ShopTileData extends Equatable {
  const ShopTileData({
    required this.booster,
    required this.quantity,
    required this.price,
    required this.locked,
    required this.unlockLevel,
    required this.affordable,
  });
  final Booster booster;

  /// 1 or 3.
  final int quantity;
  final int price;

  /// Show "Unlocks at L{unlockLevel}", not buyable.
  final bool locked;
  final int unlockLevel;
  final bool affordable;
  @override
  List<Object?> get props => [booster, quantity, price, locked, unlockLevel, affordable];
}

class ShopData extends Equatable {
  const ShopData({
    required this.coins,
    required this.tiles,
    required this.freeCoinsLeft,
    required this.freeCoinsAmount,
    required this.adAvailable,
    required this.busy,
    required this.vipActive,
    required this.storeAvailable,
    this.coinPacks = const [],
    this.starter,
    this.vipPrice,
    this.purchaseBusy,
    this.message,
  });
  final int coins;

  /// Coins tab: S, M (Popular), L, XL (Best Value).
  final List<CoinPackData> coinPacks;

  /// Offers tab: shown only during its 48 h window.
  final StarterOfferData? starter;

  /// Localised VIP price, null when the store has no VIP product.
  final String? vipPrice;

  /// Product id being bought (buttons disabled).
  final String? purchaseBusy;

  /// One-off note ("Purchases restored").
  final String? message;

  /// Boosters tab: Hint ×1, ×3, Shield ×1, ×3, Hammer ×1, ×3.
  final List<ShopTileData> tiles;
  final int freeCoinsLeft;
  final int freeCoinsAmount;
  final bool adAvailable;

  /// A rewarded ad is showing.
  final bool busy;
  final bool vipActive;

  /// False until store purchases ship: Coins and Offers tabs show "Store unavailable".
  final bool storeAvailable;
  @override
  List<Object?> get props => [
    coins,
    tiles,
    freeCoinsLeft,
    freeCoinsAmount,
    adAvailable,
    busy,
    vipActive,
    storeAvailable,
    coinPacks,
    starter,
    vipPrice,
    purchaseBusy,
    message,
  ];
}

class CoinPackData extends Equatable {
  const CoinPackData({required this.productId, required this.coins, required this.price, this.badge});
  final String productId;
  final int coins;
  final String price;

  /// "Popular" / "Best Value".
  final String? badge;
  @override
  List<Object?> get props => [productId, coins, price, badge];
}

class StarterOfferData extends Equatable {
  const StarterOfferData({
    required this.productId,
    required this.price,
    required this.coins,
    required this.boosters,
    required this.timeLeft,
  });
  final String productId;
  final String price;
  final int coins;
  final Map<Booster, int> boosters;

  /// "47:58:12".
  final String timeLeft;
  @override
  List<Object?> get props => [productId, price, coins, boosters, timeLeft];
}

class WheelSegmentData extends Equatable {
  const WheelSegmentData({required this.label, required this.odds, this.booster, this.coins = 0});
  final String label;

  /// 0..1, shown in the odds sheet (store policy).
  final double odds;
  final Booster? booster;
  final int coins;
  @override
  List<Object?> get props => [label, odds, booster, coins];
}

class WheelData extends Equatable {
  const WheelData({
    required this.segments,
    required this.freeAvailable,
    required this.adAvailable,
    required this.freeUsed,
    required this.adUsed,
    required this.timeLocked,
    required this.busy,
    required this.prizeIndex,
    required this.spinSeq,
  });

  /// 8 equal-size segments, in wheel order.
  final List<WheelSegmentData> segments;
  final bool freeAvailable;

  /// "🎬 Spin again (1 left)".
  final bool adAvailable;
  final bool freeUsed;
  final bool adUsed;

  /// Device clock went backwards: show "Your clock seems off — jungle time will return soon".
  final bool timeLocked;
  final bool busy;

  /// Segment to land on after a spin (prize already granted). Null before any spin.
  final int? prizeIndex;

  /// Changes on every spin; animate when it changes.
  final int spinSeq;
  @override
  List<Object?> get props => [
    segments,
    freeAvailable,
    adAvailable,
    freeUsed,
    adUsed,
    timeLocked,
    busy,
    prizeIndex,
    spinSeq,
  ];
}

// ------------------------------------------------------------- Daily & Streak
class DailyData extends Equatable {
  const DailyData({
    required this.dayTitle,
    required this.modifierLabel,
    required this.modifierDescription,
    required this.currentStreakDays,
    required this.currentCycleDay,
    this.clearCoinsReward = 100,
    required this.completedToday,
    required this.saverAvailable,
    required this.saverStatus,
    required this.trophyTierLabel,
    required this.timeLeft,
    required this.ladderCoins,
  });

  final String dayTitle;
  final String modifierLabel;
  final String modifierDescription;
  final int currentStreakDays;
  final int currentCycleDay; // 1..7
  final int clearCoinsReward; // 100
  final bool completedToday;
  final bool saverAvailable;
  final String saverStatus;
  final String trophyTierLabel;
  final String timeLeft;
  final List<int> ladderCoins;

  @override
  List<Object?> get props => [
    dayTitle,
    modifierLabel,
    modifierDescription,
    currentStreakDays,
    currentCycleDay,
    clearCoinsReward,
    completedToday,
    saverAvailable,
    saverStatus,
    trophyTierLabel,
    timeLeft,
    ladderCoins,
  ];
}

class DailyResultData extends Equatable {
  const DailyResultData({
    required this.dayTitle,
    required this.stars,
    required this.moves,
    required this.parMoves,
    this.clearCoins = 100,
    required this.streakDay,
    required this.streakCoins,
    required this.stampedDate,
    required this.tomorrowRewardText,
    required this.nextDailyTimeLeft,
  });

  final String dayTitle;
  final int stars;
  final int moves;
  final int parMoves;
  final int clearCoins;
  final int streakDay;
  final int streakCoins;
  final String stampedDate;
  final String tomorrowRewardText;
  final String nextDailyTimeLeft;

  @override
  List<Object?> get props => [
    dayTitle,
    stars,
    moves,
    parMoves,
    clearCoins,
    streakDay,
    streakCoins,
    stampedDate,
    tomorrowRewardText,
    nextDailyTimeLeft,
  ];
}

class StreakSaverData extends Equatable {
  const StreakSaverData({
    required this.currentStreakDays,
    required this.nextDayNumber,
    required this.nextDayCoins,
    required this.nextDayBoosterText,
    this.coinCost = 200,
    required this.canAffordCoins,
    required this.adAvailable,
  });

  final int currentStreakDays;
  final int nextDayNumber;
  final int nextDayCoins;
  final String nextDayBoosterText;
  final int coinCost;
  final bool canAffordCoins;
  final bool adAvailable;

  @override
  List<Object?> get props => [
    currentStreakDays,
    nextDayNumber,
    nextDayCoins,
    nextDayBoosterText,
    coinCost,
    canAffordCoins,
    adAvailable,
  ];
}

// ------------------------------------------------------------- Tutorials
/// A Grandpa Tortoise tip during the FTUE or a booster unlock.
class TutorialTipData extends Equatable {
  const TutorialTipData({
    required this.id,
    required this.level,
    required this.title,
    required this.body,
    this.showGotIt = true,
  });

  /// Step id, e.g. "1_tap_to_slither".
  final String id;
  final int level;
  final String title;
  final String body;

  /// False while the player must do the step itself (tap the glowing snake).
  final bool showGotIt;
  @override
  List<Object?> get props => [id, level, title, body, showGotIt];
}

/// Mechanic intro card shown before the level that introduces it.
class MechanicIntroData extends Equatable {
  const MechanicIntroData({
    required this.type,
    required this.level,
    required this.name,
    required this.rule,
    this.heartNote,
  });
  final String type;
  final int level;
  final String name;
  final String rule;
  final String? heartNote;
  @override
  List<Object?> get props => [type, level, name, rule, heartNote];
}

// ------------------------------------------------------------- Golden Slither Rush
class RushData extends Equatable {
  const RushData({
    required this.afterLevel,
    required this.total,
    required this.cleared,
    required this.coins,
    required this.msLeft,
    required this.seconds,
    required this.countdown,
    required this.playing,
    required this.perSnake,
    required this.fullClearBonus,
  });
  final int afterLevel;
  final int total;
  final int cleared;
  final int coins;
  final int msLeft;
  final int seconds;

  /// 3, 2, 1 before the clock starts; 0 once playing.
  final int countdown;
  final bool playing;
  final int perSnake;
  final int fullClearBonus;
  @override
  List<Object?> get props => [afterLevel, total, cleared, coins, msLeft, seconds, countdown, playing];
}

class RushResultData extends Equatable {
  const RushResultData({
    required this.cleared,
    required this.total,
    required this.snakeCoins,
    required this.bonus,
    required this.msLeft,
    required this.nextLevel,
  });
  final int cleared;
  final int total;
  final int snakeCoins;

  /// +100 for a full clear, else 0.
  final int bonus;
  final int msLeft;

  /// Level the Continue button opens; null after the Phase Finale.
  final int? nextLevel;
  int get totalCoins => snakeCoins + bonus;
  @override
  List<Object?> get props => [cleared, total, snakeCoins, bonus, msLeft, nextLevel];
}
