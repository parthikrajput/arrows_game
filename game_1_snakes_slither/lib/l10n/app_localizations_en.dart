// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get home => 'Home';

  @override
  String get map => 'Map';

  @override
  String get settings => 'Settings';

  @override
  String get shop => 'Shop';

  @override
  String get ranks => 'Ranks';

  @override
  String get cancel => 'Cancel';

  @override
  String get collect => 'Collect';

  @override
  String get continueLabel => 'Continue';

  @override
  String get noThanks => 'No thanks';

  @override
  String get gotIt => 'Got it';

  @override
  String get play => 'Play';

  @override
  String get replay => 'Replay';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get go => 'Go';

  @override
  String get pause => 'Pause';

  @override
  String get adUnavailable => 'Ad unavailable';

  @override
  String get storeUnavailable => 'Store unavailable';

  @override
  String coinsCount(Object count) {
    return '$count coins';
  }

  @override
  String plusCoins(Object count) {
    return '+$count coins';
  }

  @override
  String get coinsWord => 'coins';

  @override
  String get movesWord => 'moves';

  @override
  String levelN(Object level) {
    return 'Level $level';
  }

  @override
  String levelNUpper(Object level) {
    return 'LEVEL $level';
  }

  @override
  String levelShort(Object level) {
    return 'L$level';
  }

  @override
  String movesN(Object moves) {
    return 'Moves $moves';
  }

  @override
  String get hard => 'Hard';

  @override
  String get completedCheck => 'Completed';

  @override
  String get vipNoAdsPass => 'VIP No-Ads Pass';

  @override
  String get starterPack => 'Starter Pack';

  @override
  String get luckyLilyWheel => 'Lucky Lily Wheel';

  @override
  String get jungleGuide => 'Jungle Guide';

  @override
  String get dailyJunglePuzzle => 'Daily Jungle Puzzle';

  @override
  String get dailyPuzzle => 'Daily Puzzle';

  @override
  String get jungleStreak => 'Jungle Streak';

  @override
  String get streakSaver => 'Streak Saver';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String perMonth(Object price) {
    return '$price / month';
  }

  @override
  String leftCount(Object count) {
    return '($count left)';
  }

  @override
  String secondsLeft(Object seconds) {
    return '$seconds seconds left';
  }

  @override
  String starsOfThree(Object stars) {
    return '$stars of 3 stars';
  }

  @override
  String get boosterHint => 'Glow Firefly';

  @override
  String get boosterShield => 'Safety Shell';

  @override
  String get boosterHammer => 'Magic Hammer';

  @override
  String get boosterHintShort => 'Hint';

  @override
  String get boosterShieldShort => 'Shield';

  @override
  String get boosterHammerShort => 'Hammer';

  @override
  String boosterForCoins(Object booster, Object price, Object qty) {
    return '$qty $booster for $price coins';
  }

  @override
  String outOfBooster(Object booster) {
    return 'Out of $booster';
  }

  @override
  String boardLabel(Object count) {
    return 'Garden board with $count snakes';
  }

  @override
  String get introTagline => 'UNTANGLE THE JUNGLE';

  @override
  String get introSub => 'Free them all, one snake at a time';

  @override
  String get introEdition => 'PREMIUM JUNGLE EDITION';

  @override
  String get dailyCleared => 'DAILY CLEARED';

  @override
  String get dailyClearedTitle => 'Daily Jungle Puzzle\ncleared!';

  @override
  String stampedOn(Object date) {
    return 'Stamped $date';
  }

  @override
  String get stamped => 'Stamped';

  @override
  String movesPar(Object moves, Object par) {
    return '$moves moves · par $par';
  }

  @override
  String get dailyClear => 'Daily clear';

  @override
  String streakDayN(Object day) {
    return 'Jungle Streak · Day $day';
  }

  @override
  String nextDailyIn(Object time) {
    return 'Next Daily in $time';
  }

  @override
  String get paused => 'Paused';

  @override
  String get pausedSub => 'Take a breath, the snakes will wait';

  @override
  String get resume => 'Resume';

  @override
  String get restart => 'Restart';

  @override
  String get sound => 'Sound';

  @override
  String get music => 'Music';

  @override
  String get haptics => 'Haptics';

  @override
  String get colourBlind => 'Colour-blind mode';

  @override
  String get reduceMotion => 'Reduce motion';

  @override
  String get brighterNights => 'Brighter nights';

  @override
  String get batterySaver => 'Battery Saver';

  @override
  String get shareDiagnostics => 'Share diagnostics';

  @override
  String get sectionGame => 'GAME';

  @override
  String get sectionComfort => 'COMFORT';

  @override
  String get sectionPrivacy => 'PRIVACY';

  @override
  String get sectionMore => 'MORE';

  @override
  String get localSaveNote =>
      'Progress is saved on this device only. Uninstalling the app removes it; purchases come back with Restore purchases.';

  @override
  String get localSaveNoteSignIn =>
      'Progress is saved on this device. Sign in to Google Play Games to keep it if you uninstall; purchases come back with Restore purchases.';

  @override
  String get cloudSaveNote =>
      'Progress is backed up to Google Play Games; purchases come back with Restore purchases.';

  @override
  String get pipNeedsBerry => 'Pip needs a berry!';

  @override
  String get usedForLevel => 'Used for this level';

  @override
  String get watchAdHeart => 'Watch ad · +1 heart';

  @override
  String get reviveNote =>
      'The board stays as it is. Using a revive or refill gives 1 star.';

  @override
  String refillSemantic(Object cost, Object left) {
    return 'Heart Berry Refill for $cost coins, $left left';
  }

  @override
  String refillButton(Object cost) {
    return '$cost · Heart Berry Refill';
  }

  @override
  String get levelFailed => 'Level Failed!';

  @override
  String get outOfBerries =>
      'Out of heart berries. The board resets with 3 hearts.';

  @override
  String get retry => 'Retry';

  @override
  String get levelComplete => 'Level Complete!';

  @override
  String get threeStarBonus => '3-star bonus';

  @override
  String claim2x(Object coins) {
    return 'Claim 2X · $coins coins';
  }

  @override
  String get treasureChest => 'Jungle Treasure Chest!';

  @override
  String get giftBasket => 'Jungle Gift Basket!';

  @override
  String get tapToOpen => 'Tap to open';

  @override
  String get streakSaverUpper => 'STREAK SAVER';

  @override
  String get saveStreakTitle => 'Save your streak?';

  @override
  String saveStreakBody(Object booster, Object coins, Object day, Object days) {
    return 'You missed 1 day. Keep your $days-day Jungle Streak alive, and today\'s clear gives the Day $day reward: $coins coins$booster.';
  }

  @override
  String get watchAdToSave => 'Watch ad to save';

  @override
  String saveForCoins(Object coins) {
    return 'Save for $coins coins';
  }

  @override
  String get letItReset => 'Let it reset to Day 1';

  @override
  String get saverRule =>
      '1 save per 7-day cycle. The missed day\'s reward isn\'t paid.';

  @override
  String grandpaLevel(Object level) {
    return 'GRANDPA TORTOISE · LEVEL $level';
  }

  @override
  String guideLevel(Object level) {
    return 'JUNGLE GUIDE · LEVEL $level';
  }

  @override
  String newLevelBadge(Object level) {
    return 'NEW! · LEVEL $level';
  }

  @override
  String get seeAgainGuide => 'See it again in Settings › Jungle Guide';

  @override
  String get whenBorn => 'When were you born?';

  @override
  String get ageGateSub => 'This helps us keep the game right for your age.';

  @override
  String get pickBirthYear => 'Scroll to pick your birth year';

  @override
  String bornIn(Object year) {
    return 'Born in $year';
  }

  @override
  String get privacyTerms => 'Privacy Policy · Terms';

  @override
  String get today => 'Today';

  @override
  String dailySubtitle(Object coins, Object day) {
    return '$day · Reward +$coins coins';
  }

  @override
  String streakDays(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String saverSemantic(Object status) {
    return 'Streak Saver, $status';
  }

  @override
  String get cycleTrophy => 'Cycle trophy';

  @override
  String get playToday => 'Play today';

  @override
  String dayShort(Object day) {
    return 'D$day';
  }

  @override
  String gemsLeft(Object count) {
    return '$count gems left';
  }

  @override
  String get tapSnakeSlide => 'Tap a snake to slide it out';

  @override
  String mongooseHp(Object hp) {
    return 'Mongoose HP $hp';
  }

  @override
  String heartsSemantic(Object hearts, Object max) {
    return '$hearts of $max hearts';
  }

  @override
  String shellShieldSuffix(Object count) {
    return ', shell shield $count';
  }

  @override
  String get hammerPrompt => 'Tap a snake or rock';

  @override
  String get cancelHammer => 'Cancel hammer';

  @override
  String boosterOpensAt(Object booster, Object level) {
    return '$booster, opens at level $level';
  }

  @override
  String boosterUsed(Object booster, Object cap, Object used) {
    return '$booster, used $used of $cap';
  }

  @override
  String boosterBuyMore(Object booster) {
    return '$booster, buy more';
  }

  @override
  String boosterLeft(Object booster, Object count) {
    return '$booster, $count left';
  }

  @override
  String opensAtL(Object level) {
    return 'Opens at L$level';
  }

  @override
  String get buyPlus => '+ Buy';

  @override
  String get inviteFriends => 'Invite Friends';

  @override
  String get inviteBody =>
      'Share Snakes Slither with your friends and receive 200 Coins for every friend who joins!';

  @override
  String get plus200Coins => '+200 COINS';

  @override
  String get inviteCopied => 'Invite link copied to clipboard! (+200 🪙)';

  @override
  String get shareLink => 'Share Link';

  @override
  String get pipPlatform => 'Pip the snake on a platform';

  @override
  String get allLevelsCleared => 'All levels cleared';

  @override
  String playLevelN(Object level) {
    return 'Play Level $level';
  }

  @override
  String get moreLevelsSoon => 'MORE LEVELS SOON';

  @override
  String get playNow => 'PLAY NOW';

  @override
  String levelShortDot(Object level) {
    return 'Lv.$level';
  }

  @override
  String get inviteSemantic => 'Invite friends, earn 200 coins';

  @override
  String levelsSemantic(Object cleared, Object total) {
    return 'Levels, $cleared of $total cleared';
  }

  @override
  String get levels => 'Levels';

  @override
  String dailyPuzzleSemantic(Object modifier) {
    return 'Daily Puzzle, $modifier';
  }

  @override
  String get todaysPuzzle => 'Today\'s puzzle';

  @override
  String unlocksAtL(Object level) {
    return 'Unlocks at L$level';
  }

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get wheelFreeSpinSemantic => 'Lucky Lily Wheel, 1 free spin';

  @override
  String get freeSpin => 'FREE SPIN';

  @override
  String get spin => 'SPIN';

  @override
  String get highestLv => 'Highest Lv';

  @override
  String get highestLevelCleared => 'Highest level cleared';

  @override
  String get stars => 'Stars';

  @override
  String get totalStars => 'Total stars, levels 1–500';

  @override
  String get streak => 'Streak';

  @override
  String get totalStreakDays => 'Total Daily streak days';

  @override
  String get leaderboards => 'Leaderboards';

  @override
  String get you => 'You';

  @override
  String get openPlayGames => 'Open Play Games ▸';

  @override
  String get leaderboardsUnavailable => 'Leaderboards unavailable';

  @override
  String get rankBlurb => 'See how you rank against players everywhere.';

  @override
  String get offlineRanks =>
      'Your stats are saved on this device. Online ranks need Play Games or Game Center.';

  @override
  String get biomeBackyard => 'Pip\'s Backyard';

  @override
  String get biomeMeadow => 'Garden Meadow';

  @override
  String get biomeBamboo => 'Bamboo Grove';

  @override
  String get biomeMango => 'Mango Orchard';

  @override
  String get biomeSwamp => 'Misty Swamp';

  @override
  String get biomeMoonlit => 'Moonlit Jungle';

  @override
  String get jumpToLevel => 'Jump to Level';

  @override
  String enterLevel(Object max) {
    return 'Enter level 1–$max';
  }

  @override
  String get levelMap => 'Level Map';

  @override
  String get searchLevel => 'Search level';

  @override
  String get botsOn => '🤖 Bots ON';

  @override
  String get bots => '🤖 Bots';

  @override
  String get jumpToCurrent => 'Jump to current level';

  @override
  String get hardLower => 'hard';

  @override
  String get botsModeLower => 'bots mode';

  @override
  String get lockedLower => 'locked';

  @override
  String get currentLower => 'current';

  @override
  String nStars(Object stars) {
    return '$stars stars';
  }

  @override
  String get newBadge => 'NEW!';

  @override
  String bestStars(Object stars) {
    return 'best $stars of 3 stars';
  }

  @override
  String get newLevel => 'new level';

  @override
  String movesParShort(Object moves) {
    return '$moves moves par';
  }

  @override
  String get noTimer => 'no timer';

  @override
  String get botsModeUpper => '🤖 BOTS MODE';

  @override
  String levelStartInfo(Object moves) {
    return '3 hearts · $moves · tap snakes out';
  }

  @override
  String get botAutoPlay => '🤖 Bot Auto-Play';

  @override
  String get phaseCompleteBadge => 'PHASE 1 COMPLETE · LEVEL 500';

  @override
  String get gardenHero => 'Garden Hero!';

  @override
  String get phaseCompleteBody =>
      'You freed every snake in Phase 1, all 500 levels. The Mongoose King tipped his hat and left the garden.';

  @override
  String get phase2Soon => 'Phase 2 coming soon';

  @override
  String get replayFor3Stars => 'Replay for 3 stars';

  @override
  String rushSecondsTapFast(Object seconds) {
    return '$seconds seconds — tap fast!';
  }

  @override
  String rushPerSnake(Object coins) {
    return '+$coins coins for every golden snake';
  }

  @override
  String rushClearAll(Object bonus, Object total) {
    return 'Clear all $total for +$bonus bonus';
  }

  @override
  String get rushNoHearts => 'No hearts, no boosters, no bonks';

  @override
  String rushBadgeAfter(Object level) {
    return 'BONUS ROUND · AFTER LEVEL $level';
  }

  @override
  String get rushTitle => 'Golden Slither Rush!';

  @override
  String get start => 'START';

  @override
  String get rushTitleUpper => 'GOLDEN SLITHER RUSH';

  @override
  String get timeLeftLower => 'time left';

  @override
  String get snakesOut => 'snakes out';

  @override
  String rushPlayHint(Object bonus, Object total) {
    return 'Tap fast! No hearts, no boosters. Clear all $total before time runs out for +$bonus';
  }

  @override
  String rushSkipKeep(Object coins) {
    return 'Skip (keep $coins coins)';
  }

  @override
  String get rushComplete => 'Rush complete!';

  @override
  String get timesUp => 'Time\'s up!';

  @override
  String get goldenSnakesOut => 'Golden snakes out';

  @override
  String get fullClearBonus => 'Full clear bonus';

  @override
  String get timeLeft => 'Time left';

  @override
  String continueToLevel(Object level) {
    return 'Continue to Level $level';
  }

  @override
  String get wheelOddsBadge => 'LUCKY LILY WHEEL ODDS';

  @override
  String get wheelOdds => 'Lucky Lily Wheel odds';

  @override
  String get privacyChoices => 'Privacy choices';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get coinPacks => 'Coin packs';

  @override
  String get starterAndVip => 'Starter Pack and VIP No-Ads Pass';

  @override
  String freeCoins(Object coins) {
    return 'Free +$coins coins';
  }

  @override
  String watchAdLeftToday(Object left) {
    return 'Watch an ad · $left left today';
  }

  @override
  String get watch => 'Watch';

  @override
  String get shopFooter => 'Restore purchases · Terms · Privacy';

  @override
  String get vipActiveThanks => 'Active · thank you!';

  @override
  String get vipBlurb =>
      'No interstitial or banner ads · rewarded ads stay optional';

  @override
  String storeReadyLater(Object what) {
    return '$what will appear here when the store is ready.';
  }

  @override
  String get tabBoosters => 'Boosters';

  @override
  String get tabCoins => 'Coins';

  @override
  String get tabOffers => 'Offers';

  @override
  String boosterUnlocksAt(Object booster, Object level) {
    return '$booster, unlocks at level $level';
  }

  @override
  String get vipTagline => 'Play the garden without interruptions';

  @override
  String get noBannerAds => 'No banner ads';

  @override
  String get noInterstitials => 'No interstitial ads between levels';

  @override
  String get rewardedOptional =>
      'Rewarded ads stay optional (revive, 2X, free coins)';

  @override
  String get vipRenewal =>
      'Auto-renews every month until you cancel. Cancel anytime in your store\'s subscriptions. If it ends, ads come back.';

  @override
  String get vipActive => 'VIP active';

  @override
  String get subscribe => 'Subscribe';

  @override
  String get restoreTermsPrivacy => 'Restore · Terms · Privacy';

  @override
  String starterBadge(Object time) {
    return '$time left · one time only';
  }

  @override
  String get starterTagline => 'A head start for your jungle adventure';

  @override
  String get starterAlsoInShop => 'Also in Shop → Offers until the timer ends.';

  @override
  String get showPrizeOdds => 'Show prize odds';

  @override
  String get clockOff => 'Your clock seems off — jungle time will return soon';

  @override
  String youWon(Object prize) {
    return 'You won $prize!';
  }

  @override
  String get freeSpinUsed => 'Free spin used today';

  @override
  String get spinFree => 'SPIN FREE';

  @override
  String get watchAdSpinSemantic => 'Watch an ad to spin again';

  @override
  String get comeBackTomorrow => 'Come back tomorrow';

  @override
  String get watchAdSpinAgain => 'Watch ad · spin again (1 left)';

  @override
  String get wheelRule => '1 free spin a day · spins can\'t be bought';

  @override
  String get prizeOdds => 'Prize odds';

  @override
  String get dontGiveUp => 'Don\'t give up!';

  @override
  String get wheelOddsNote =>
      'Slices look the same size, but these chances are the real ones. Spins can\'t be bought.';

  @override
  String get badgePopular => 'Popular';

  @override
  String get badgeBestValue => 'Best Value';

  @override
  String get heartBonk => 'Bonk = −1 heart berry';

  @override
  String get heartCounter => 'Counter at 0 = −1 heart berry';

  @override
  String get m001Name => 'Garden Rock';

  @override
  String get m001Rule =>
      'A rock blocks any snake that heads into it. Clear the other snakes first, or slither around it.';

  @override
  String get m002Name => 'Fallen Log';

  @override
  String get m002Rule =>
      'A long log blocks every lane that crosses it. The Hammer can smash the whole log.';

  @override
  String get m003Name => 'Frost Coil';

  @override
  String get m003Rule =>
      'A frozen snake thaws after its number of neighbours slither out.';

  @override
  String get m004Name => 'Bamboo Cage & Key';

  @override
  String get m004Rule =>
      'The cage opens when the snake carrying the matching key leaves.';

  @override
  String get m005Name => 'Flower Gate';

  @override
  String get m005Rule =>
      'Only snakes of the flower\'s colour may pass through.';

  @override
  String get m006Name => 'Bamboo One-Way';

  @override
  String get m006Rule => 'Pass only in the arrow\'s direction.';

  @override
  String get m007Name => 'Lotus Bud Gate';

  @override
  String get m007Rule => 'The bud opens for good after its number of moves.';

  @override
  String get m008Name => 'Rabbit Burrows';

  @override
  String get m008Rule =>
      'Go in one burrow, come out of its twin, same direction.';

  @override
  String get m009Name => 'Branch Lever & Twig Gates';

  @override
  String get m009Rule =>
      'Tap the lever to open or close every linked twig gate. It costs 1 move.';

  @override
  String get m010Name => 'Jungle Mist';

  @override
  String get m010Rule =>
      'Snakes under the mist are hidden. A snake touching the mist clears it when it leaves.';

  @override
  String get m011Name => 'Vine-Tied Twins';

  @override
  String get m011Rule =>
      'Tap one twin and both slither. If either is blocked, both bonk.';

  @override
  String get m012Name => 'Sleepy Python';

  @override
  String get m012Rule =>
      'The first tap wakes it up (1 move). The next tap slithers it out.';

  @override
  String get m013Name => 'Spinning Lilypad';

  @override
  String get m013Rule =>
      'Tap the snake\'s head to turn it a quarter turn clockwise (1 move).';

  @override
  String get m014Name => 'Mushroom Bumper';

  @override
  String get m014Rule => 'Lanes bounce off the mushroom at a right angle.';

  @override
  String get m015Name => 'Root Bridge';

  @override
  String get m015Rule =>
      'Snakes can cross under the bridge in the other direction.';

  @override
  String get m016Name => 'Termite Mound';

  @override
  String get m016Rule =>
      'Every snake that slithers past it knocks off 1 HP. At 0 it crumbles.';

  @override
  String get m017Name => 'Restless Caterpillar';

  @override
  String get m017Rule =>
      'Get it out before its counter runs out, or lose a heart berry.';

  @override
  String get m018Name => 'Fern Fork Switch';

  @override
  String get m018Rule =>
      'Lanes turn left or right here. Tap the switch to flip it (1 move).';

  @override
  String get m019Name => 'Mossy Pressure Stone';

  @override
  String get m019Rule =>
      'Its gate stays open only while a snake lies on the stone.';

  @override
  String get m020Name => 'Home Burrow';

  @override
  String get m020Rule =>
      'A hole in the garden: any snake whose lane reaches it slithers home.';

  @override
  String get m021Name => 'Phantom Snake';

  @override
  String get m021Rule =>
      'Solid on even moves, a see-through ghost on odd moves.';

  @override
  String get m022Name => 'Reverse Slither';

  @override
  String get m022Rule =>
      'This snake leaves tail first. Follow the arrow on its tail.';

  @override
  String get m023Name => 'Two-Headed Hydra';

  @override
  String get m023Rule =>
      'Two heads! Tap near the end you want it to leave from.';

  @override
  String get m024Name => 'Giant Anaconda';

  @override
  String get m024Rule => 'A wide snake needs a lane two cells wide.';

  @override
  String get m025Name => 'Patrolling Beetle';

  @override
  String get m025Rule =>
      'The beetle walks its loop one step every move and blocks lanes.';

  @override
  String get m026Name => 'Jungle Gems';

  @override
  String get m026Rule => 'Collect every gem by slithering over it to win.';

  @override
  String get m027Name => 'Creeping Vine';

  @override
  String get m027Rule =>
      'The vine grows a cell every few moves. The Hammer cuts a cell.';

  @override
  String get m028Name => 'Hatch Order Snakes';

  @override
  String get m028Rule => 'Numbered snakes leave in order: 1, then 2, then 3.';

  @override
  String get m029Name => 'Hedge Border';

  @override
  String get m029Rule => 'No snake can leave through a hedge on the edge.';

  @override
  String get m030Name => 'Flower Arch Exit';

  @override
  String get m030Rule =>
      'Only snakes of the arch\'s colour may leave through it.';

  @override
  String get m031Name => 'Closing Hedge Gap';

  @override
  String get m031Rule =>
      'The gap in the hedge closes for good after its number of moves.';

  @override
  String get m032Name => 'Canopy & Ground';

  @override
  String get m032Rule =>
      'Snakes up in the canopy cover the ones below. Free the top first.';

  @override
  String get m033Name => 'Petal Cage';

  @override
  String get m033Rule =>
      'The caged snake is free once every other snake of the cage\'s colour is gone.';

  @override
  String get m034Name => 'Whirl Stump';

  @override
  String get m034Rule =>
      'Tap the stump\'s centre to turn everything inside a quarter turn (1 move).';

  @override
  String get m035Name => 'Mama Snake';

  @override
  String get m035Rule =>
      'When Mama leaves, a baby hatches from the eggs as soon as they are clear.';

  @override
  String get m036Name => 'Hungry Caterpillar';

  @override
  String get m036Rule =>
      'It only leaves if its lane passes a berry. No berry = bonk.';

  @override
  String get m037Name => 'Sticky Swamp Mud';

  @override
  String get m037Rule =>
      'A snake that slides into mud stops there. Tap again to pull it out.';

  @override
  String get m038Name => 'Bouncy Fern Pad';

  @override
  String get m038Rule =>
      'The lane hops over the next cell. It can hop a rock, never a snake.';

  @override
  String get m039Name => 'Pond Twins';

  @override
  String get m039Rule =>
      'Tap one and its mirror twin slithers too. Both lanes must be clear.';

  @override
  String get m040Name => 'Jungle Night';

  @override
  String get m040Rule =>
      'It\'s dark! Only the last snake you moved glows. Hold a snake to light its path.';

  @override
  String get m041Name => 'Chameleon Snake';

  @override
  String get m041Rule => 'Its colour changes every move: red, green, blue…';

  @override
  String get m042Name => 'Dry Twig Bridge';

  @override
  String get m042Rule => 'One snake may cross, then it snaps into a blocker.';

  @override
  String get m043Name => 'Big Knot Cage';

  @override
  String get m043Rule => 'Needs every key snake to leave before it opens.';

  @override
  String get m044Name => 'Twisty Burrow';

  @override
  String get m044Rule =>
      'Go in one burrow and come out of its twin facing a new way.';

  @override
  String get m045Name => 'Root Gear Lever';

  @override
  String get m045Rule =>
      'One tap turns every linked lilypad a quarter turn (1 move).';

  @override
  String get m046Name => 'Tail-Biter Loop';

  @override
  String get m046Rule =>
      'This snake bites its tail until its key snake leaves.';

  @override
  String get m047Name => 'Growing Caterpillar';

  @override
  String get m047Rule => 'Its tail grows a cell every few moves. Hurry!';

  @override
  String get m048Name => 'Snake Parade';

  @override
  String get m048Rule =>
      'Tap one and every parade snake of that colour slithers together.';

  @override
  String get m049Name => 'Grumpy Mongoose';

  @override
  String get m049Rule =>
      'Each linked snake that leaves takes 1 HP. At 0 the mongoose leaves in a puff of leaves.';

  @override
  String get tip1TapTitle => 'Tap a snake to slither out!';

  @override
  String get tip1TapBody => 'Only the glowing snake can be tapped right now.';

  @override
  String get tip2BonkTitle => 'Ouch! A bonk costs 1 Heart Berry.';

  @override
  String get tip2BonkBody =>
      'A snake bonks when something is in its way. Free the snake in front first.';

  @override
  String get tip2OrderTitle => 'Order matters';

  @override
  String get tip2OrderBody =>
      'Tap the snake with a clear path first, then the others can follow.';

  @override
  String get tip3HintTitle => 'Stuck? Ask the Glow Firefly';

  @override
  String get tip3HintBody =>
      'Tap the Firefly and it lights up the next snake to move. Here are 3 free!';

  @override
  String get tip4HeartsTitle => 'Your Heart Berries';

  @override
  String get tip4HeartsBody =>
      'You have 3 per try. Run out and you get a Second Chance to keep going.';

  @override
  String get tip5PreviewTitle => 'Peek before you tap';

  @override
  String get tip5PreviewBody =>
      'Press and hold a snake to see its path: green is clear, red is blocked. It\'s free!';

  @override
  String get tip6AnywhereTitle => 'Tap anywhere on a snake';

  @override
  String get tip6AnywhereBody =>
      'Head, middle or tail, any part works. Caterpillars slither the same way!';

  @override
  String get tip7MovesTitle => 'Count your moves';

  @override
  String get tip7MovesBody =>
      'Every slither and every bonk is one move. Peeking is free.';

  @override
  String get tip8CurvyTitle => 'Curvy snakes';

  @override
  String get tip8CurvyBody =>
      'A curvy snake still leaves head first, straight ahead. Plan the order!';

  @override
  String get tip9AheadTitle => 'Think ahead';

  @override
  String get tip9AheadBody =>
      'Free the snake that unblocks the most others first.';

  @override
  String get tip10GiftTitle => 'A gift awaits!';

  @override
  String get tip10GiftBody =>
      'Finish this level to open your first Jungle Gift Basket.';

  @override
  String get tipShieldTitle => 'New: Safety Shell Shield';

  @override
  String get tipShieldBody =>
      'It blocks your next 2 bonks, so no heart berry is lost. Here\'s 1 free!';

  @override
  String get tipHammerTitle => 'New: Magic Stone Hammer';

  @override
  String get tipHammerBody =>
      'Tap it, then tap a snake or a rock to smash it away. Here\'s 1 free!';

  @override
  String get failTip1 => 'Tip: hold a snake to preview its path';

  @override
  String get failTip2 =>
      'Tip: free the snake that blocks the most others first';

  @override
  String get failTip3 => 'Tip: the Glow Firefly shows the next safe move';

  @override
  String get failTip4 =>
      'Tip: the Safety Shell Shield blocks your next 2 bonks';

  @override
  String get failTip5 =>
      'Tip: a curvy snake still leaves straight from its head';

  @override
  String get failTip6 => 'Tip: Retry is always free';

  @override
  String get modClassic => 'Classic';

  @override
  String get modClassicDesc => 'Standard rules; clear all snakes.';

  @override
  String get modParMoves => 'Par Moves';

  @override
  String get modParMovesDesc => 'Finish within par moves for 3 stars!';

  @override
  String get modOneHeart => 'One Heart';

  @override
  String get modOneHeartDesc => 'Only 1 heart! Tread carefully.';

  @override
  String get modFogDay => 'Fog Day';

  @override
  String get modFogDayDesc => 'Jungle mist covers parts of the board.';

  @override
  String get modKeyHunt => 'Key Hunt';

  @override
  String get modKeyHuntDesc => 'Collect keys to open bamboo cages.';

  @override
  String get modBigBoard => 'Big Board';

  @override
  String get modBigBoardDesc => 'An expanded garden grid.';

  @override
  String get modMiniBoss => 'Mini Boss';

  @override
  String get modMiniBossDesc => 'Grumpy Mongoose blocks the paths.';

  @override
  String get monday => 'Monday';

  @override
  String get tuesday => 'Tuesday';

  @override
  String get wednesday => 'Wednesday';

  @override
  String get thursday => 'Thursday';

  @override
  String get friday => 'Friday';

  @override
  String get saturday => 'Saturday';

  @override
  String get sunday => 'Sunday';

  @override
  String get stuckTitle => 'The snakes are stuck';

  @override
  String get stuckSub => 'No heart lost, and this is not a fail';

  @override
  String get stuckBody =>
      'From here, no order of moves can clear the garden. Start this level again with full hearts.';

  @override
  String get stuckRestart => 'Restart level';

  @override
  String get hintNoSolution => 'No way out from here. Try Restart.';

  @override
  String get notEnoughCoins => 'Not enough coins';

  @override
  String get restartConfirm => 'Restart this level?';

  @override
  String get levelUnavailable => 'Level unavailable';

  @override
  String plusOneBooster(Object booster) {
    return ' + 1 $booster';
  }

  @override
  String oneBooster(Object booster) {
    return '1 $booster';
  }

  @override
  String tomorrowReward(Object booster, Object coins, Object day) {
    return 'Tomorrow: Day $day · $coins coins$booster';
  }

  @override
  String get adFailed => 'Could not play rewarded ad.';

  @override
  String get saverOfferTap => 'Offer waiting · Tap';

  @override
  String get saverUsedCycle => 'Used this cycle';

  @override
  String get saverAvailable => 'Available · 1/cycle';

  @override
  String get wheelHint => 'Hint';

  @override
  String get wheelShield => 'Shield';

  @override
  String get wheelHammer => 'Hammer';

  @override
  String get purchaseFailed => 'Purchase failed. Please try again.';

  @override
  String get purchasesRestored => 'Purchases restored';

  @override
  String get restoreFailed =>
      'Could not restore purchases. Check your connection.';

  @override
  String get waitingStore => 'Waiting for the store…';

  @override
  String get purchasePending =>
      'Your purchase will arrive once it is verified.';

  @override
  String get purchaseUnverified => 'This purchase could not be verified.';

  @override
  String get thankYou => 'Thank you!';

  @override
  String reportSent(Object id) {
    return 'Report $id sent. Quote this ID if you contact support.';
  }

  @override
  String reportCopiedStore(Object id) {
    return 'Report $id copied. Paste it in a message from the store page.';
  }

  @override
  String reportCopiedNoLog(Object id) {
    return 'Report $id copied. Turn on Share diagnostics to add the log.';
  }

  @override
  String get loadingWord => 'LOADING';

  @override
  String get freeSpinTile => 'Free spin';

  @override
  String get dailyTile => 'Daily';

  @override
  String get spinTile => 'Spin';

  @override
  String get hardLevelTip => 'Hard level! Plan before you tap';

  @override
  String get blockedTip => 'Red means the path is blocked';

  @override
  String get hintTip => 'Tap the glowing snake';

  @override
  String gemsProgress(int left) {
    return '$left gems left';
  }

  @override
  String get boardTip31 => 'Free a neighbour to melt the ice';

  @override
  String get boardTip41 => 'Free the key snake to open its cage';

  @override
  String get boardTip61 => 'Snakes cross only along the arrow';

  @override
  String get boardTip81 => 'In one burrow, out of its twin';

  @override
  String get boardTip91 => 'Tap the lever to open the gate';

  @override
  String get boardTip101 => 'Free a snake beside the mist';

  @override
  String get boardTip131 => 'Tap the lilypad to turn its snake';

  @override
  String get boardTip161 => 'Slide past a mound to crack it';

  @override
  String get boardTip191 => 'This snake holds the gate open';

  @override
  String get boardTip251 => 'The beetle takes one step each move';

  @override
  String get boardTip261 => 'Slide over every gem to win';

  @override
  String get boardTip291 => 'No way out through the hedge';

  @override
  String get boardTip321 => 'Free the top snakes first';

  @override
  String get boardTip341 => 'Tap the stump to turn its snakes';

  @override
  String get boardTip351 => 'A baby snake hatches in the nest';

  @override
  String get boardTip401 => 'Light follows your last snake';

  @override
  String get boardTip491 => 'Free the linked snakes to tire him';

  @override
  String get boardTip500 => 'Beat the Mongoose King!';

  @override
  String get trophyBronze => '🥉 Bronze Coil';

  @override
  String get trophySilver => '🥈 Silver Coil';

  @override
  String get trophyGold => '🥇 Gold Coil';

  @override
  String get trophyPlatinum => '💎 Platinum Coil';

  @override
  String get trophyDiamond => '👑 Diamond Coil';

  @override
  String hoursMinutesLeft(int hours, int minutes) {
    return '${hours}h ${minutes}m left';
  }

  @override
  String hoursMinutes(int hours, int minutes) {
    return '$hours h $minutes m';
  }

  @override
  String get leaderboardError => 'Unable to load global leaderboard.';

  @override
  String get leaderboardEmpty => 'No scores yet. Clear a level to claim #1!';

  @override
  String get yourRank => 'Your Rank';

  @override
  String get restoredFromBackup => 'Your progress was restored from a backup.';

  @override
  String get nothingToRestore => 'No purchases to restore.';

  @override
  String get startupFailed =>
      'The game could not start. Please close it and try again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get problemReportTitle => 'Snakes Slither problem report';

  @override
  String problemReportId(String id) {
    return 'Report ID: $id';
  }

  @override
  String problemReportVersion(String version) {
    return 'Version: $version';
  }

  @override
  String problemReportPlatform(String platform) {
    return 'Platform: $platform';
  }

  @override
  String problemReportHighestLevel(int level) {
    return 'Highest level: $level';
  }

  @override
  String get cloudSave => 'Google Play Games';

  @override
  String get cloudSaveLink => 'Sign in';

  @override
  String get cloudSaveOn => 'Signed in';

  @override
  String get cloudSaveBusy => 'Signing in…';

  @override
  String get cloudSaveRetry => 'Try again';

  @override
  String get cloudConflictBadge => 'CLOUD SAVE';

  @override
  String get cloudConflictTitle => 'Which save do you keep?';

  @override
  String get cloudConflictBody =>
      'This Google Play Games account already has a saved game. The save you don\'t pick will be replaced.';

  @override
  String get cloudThisDevice => 'This device';

  @override
  String get cloudSaved => 'Cloud save';

  @override
  String cloudSaveSummary(int level, int stars, int coins) {
    return 'Level $level · $stars stars · $coins coins';
  }

  @override
  String get cloudKeepDevice => 'Keep this device';

  @override
  String get cloudKeepCloud => 'Keep cloud save';

  @override
  String get cloudRestored => 'Your cloud save is loaded.';

  @override
  String get reviewBadge => 'YOUR REVIEW';

  @override
  String get reviewTitle => 'Enjoying Snakes Slither?';

  @override
  String get reviewBody =>
      'Tell us what you think. Your review helps us make the game better.';

  @override
  String get reviewTapStar => 'Tap a star to rate';

  @override
  String get reviewRating1 => 'Not for me';

  @override
  String get reviewRating2 => 'Could be better';

  @override
  String get reviewRating3 => 'It\'s okay';

  @override
  String get reviewRating4 => 'I like it';

  @override
  String get reviewRating5 => 'I love it!';

  @override
  String get reviewCommentHint => 'Tell us more (optional)';

  @override
  String get reviewSubmit => 'Send review';

  @override
  String get reviewNotNow => 'Not now';

  @override
  String get reviewThanksTitle => 'Thank you!';

  @override
  String get reviewThanksBody =>
      'Your review was sent. Pip is wiggling with joy.';

  @override
  String reviewStarLabel(int count) {
    return '$count of 5 stars';
  }

  @override
  String get updateBadge => 'NEW UPDATE';

  @override
  String get updateTitle => 'A new update is here!';

  @override
  String get updateBody =>
      'Update Snakes Slither to get the newest levels, fixes and a smoother game.';

  @override
  String get updateForcedBody =>
      'This version is too old to keep playing. Please update to continue.';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateLater => 'Later';

  @override
  String get dailyReminders => 'Daily reminders';

  @override
  String get remindStreakTitle => 'Keep your Jungle Streak!';

  @override
  String remindStreakBody(int coins, int day) {
    return 'Play today\'s Daily Puzzle before midnight. Day $day reward: $coins coins.';
  }

  @override
  String get remindSaverTitle => 'You can still save your streak';

  @override
  String remindSaverBody(int day) {
    return 'You missed a day. Open the game today to carry on from Day $day.';
  }

  @override
  String remindDailyTitle(String modifier) {
    return 'Daily Puzzle: $modifier';
  }

  @override
  String get reminderBadge => 'DAILY REMINDER';

  @override
  String get reminderAskTitle => 'Want a reminder?';

  @override
  String get reminderAskBody =>
      'We\'ll help you keep your Jungle Streak, with at most one reminder a day. You can turn it off in Settings.';

  @override
  String get reminderAskYes => 'Remind me';

  @override
  String get reminderAskNo => 'Not now';

  @override
  String get remindersBlocked =>
      'Notifications are off for this game. Allow them in your phone\'s settings.';

  @override
  String get openPhoneSettings => 'Open settings';
}
