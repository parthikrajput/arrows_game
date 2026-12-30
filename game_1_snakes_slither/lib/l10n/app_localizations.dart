import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @map.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// No description provided for @ranks.
  ///
  /// In en, this message translates to:
  /// **'Ranks'**
  String get ranks;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @collect.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get collect;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @noThanks.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get noThanks;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get replay;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @go.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @adUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Ad unavailable'**
  String get adUnavailable;

  /// No description provided for @storeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Store unavailable'**
  String get storeUnavailable;

  /// No description provided for @coinsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} coins'**
  String coinsCount(Object count);

  /// No description provided for @plusCoins.
  ///
  /// In en, this message translates to:
  /// **'+{count} coins'**
  String plusCoins(Object count);

  /// No description provided for @coinsWord.
  ///
  /// In en, this message translates to:
  /// **'coins'**
  String get coinsWord;

  /// No description provided for @movesWord.
  ///
  /// In en, this message translates to:
  /// **'moves'**
  String get movesWord;

  /// No description provided for @levelN.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelN(Object level);

  /// No description provided for @levelNUpper.
  ///
  /// In en, this message translates to:
  /// **'LEVEL {level}'**
  String levelNUpper(Object level);

  /// No description provided for @levelShort.
  ///
  /// In en, this message translates to:
  /// **'L{level}'**
  String levelShort(Object level);

  /// No description provided for @movesN.
  ///
  /// In en, this message translates to:
  /// **'Moves {moves}'**
  String movesN(Object moves);

  /// No description provided for @hard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get hard;

  /// No description provided for @completedCheck.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedCheck;

  /// No description provided for @vipNoAdsPass.
  ///
  /// In en, this message translates to:
  /// **'VIP No-Ads Pass'**
  String get vipNoAdsPass;

  /// No description provided for @starterPack.
  ///
  /// In en, this message translates to:
  /// **'Starter Pack'**
  String get starterPack;

  /// No description provided for @luckyLilyWheel.
  ///
  /// In en, this message translates to:
  /// **'Lucky Lily Wheel'**
  String get luckyLilyWheel;

  /// No description provided for @jungleGuide.
  ///
  /// In en, this message translates to:
  /// **'Jungle Guide'**
  String get jungleGuide;

  /// No description provided for @dailyJunglePuzzle.
  ///
  /// In en, this message translates to:
  /// **'Daily Jungle Puzzle'**
  String get dailyJunglePuzzle;

  /// No description provided for @dailyPuzzle.
  ///
  /// In en, this message translates to:
  /// **'Daily Puzzle'**
  String get dailyPuzzle;

  /// No description provided for @jungleStreak.
  ///
  /// In en, this message translates to:
  /// **'Jungle Streak'**
  String get jungleStreak;

  /// No description provided for @streakSaver.
  ///
  /// In en, this message translates to:
  /// **'Streak Saver'**
  String get streakSaver;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @perMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} / month'**
  String perMonth(Object price);

  /// No description provided for @leftCount.
  ///
  /// In en, this message translates to:
  /// **'({count} left)'**
  String leftCount(Object count);

  /// No description provided for @secondsLeft.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds left'**
  String secondsLeft(Object seconds);

  /// No description provided for @starsOfThree.
  ///
  /// In en, this message translates to:
  /// **'{stars} of 3 stars'**
  String starsOfThree(Object stars);

  /// No description provided for @boosterHint.
  ///
  /// In en, this message translates to:
  /// **'Glow Firefly'**
  String get boosterHint;

  /// No description provided for @boosterShield.
  ///
  /// In en, this message translates to:
  /// **'Safety Shell'**
  String get boosterShield;

  /// No description provided for @boosterHammer.
  ///
  /// In en, this message translates to:
  /// **'Magic Hammer'**
  String get boosterHammer;

  /// No description provided for @boosterHintShort.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get boosterHintShort;

  /// No description provided for @boosterShieldShort.
  ///
  /// In en, this message translates to:
  /// **'Shield'**
  String get boosterShieldShort;

  /// No description provided for @boosterHammerShort.
  ///
  /// In en, this message translates to:
  /// **'Hammer'**
  String get boosterHammerShort;

  /// No description provided for @boosterForCoins.
  ///
  /// In en, this message translates to:
  /// **'{qty} {booster} for {price} coins'**
  String boosterForCoins(Object booster, Object price, Object qty);

  /// No description provided for @outOfBooster.
  ///
  /// In en, this message translates to:
  /// **'Out of {booster}'**
  String outOfBooster(Object booster);

  /// No description provided for @boardLabel.
  ///
  /// In en, this message translates to:
  /// **'Garden board with {count} snakes'**
  String boardLabel(Object count);

  /// No description provided for @introTagline.
  ///
  /// In en, this message translates to:
  /// **'UNTANGLE THE JUNGLE'**
  String get introTagline;

  /// No description provided for @introSub.
  ///
  /// In en, this message translates to:
  /// **'Free them all, one snake at a time'**
  String get introSub;

  /// No description provided for @introEdition.
  ///
  /// In en, this message translates to:
  /// **'PREMIUM JUNGLE EDITION'**
  String get introEdition;

  /// No description provided for @dailyCleared.
  ///
  /// In en, this message translates to:
  /// **'DAILY CLEARED'**
  String get dailyCleared;

  /// No description provided for @dailyClearedTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Jungle Puzzle\ncleared!'**
  String get dailyClearedTitle;

  /// No description provided for @stampedOn.
  ///
  /// In en, this message translates to:
  /// **'Stamped {date}'**
  String stampedOn(Object date);

  /// No description provided for @stamped.
  ///
  /// In en, this message translates to:
  /// **'Stamped'**
  String get stamped;

  /// No description provided for @movesPar.
  ///
  /// In en, this message translates to:
  /// **'{moves} moves · par {par}'**
  String movesPar(Object moves, Object par);

  /// No description provided for @dailyClear.
  ///
  /// In en, this message translates to:
  /// **'Daily clear'**
  String get dailyClear;

  /// No description provided for @streakDayN.
  ///
  /// In en, this message translates to:
  /// **'Jungle Streak · Day {day}'**
  String streakDayN(Object day);

  /// No description provided for @nextDailyIn.
  ///
  /// In en, this message translates to:
  /// **'Next Daily in {time}'**
  String nextDailyIn(Object time);

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @pausedSub.
  ///
  /// In en, this message translates to:
  /// **'Take a breath, the snakes will wait'**
  String get pausedSub;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get music;

  /// No description provided for @haptics.
  ///
  /// In en, this message translates to:
  /// **'Haptics'**
  String get haptics;

  /// No description provided for @colourBlind.
  ///
  /// In en, this message translates to:
  /// **'Colour-blind mode'**
  String get colourBlind;

  /// No description provided for @reduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get reduceMotion;

  /// No description provided for @brighterNights.
  ///
  /// In en, this message translates to:
  /// **'Brighter nights'**
  String get brighterNights;

  /// No description provided for @batterySaver.
  ///
  /// In en, this message translates to:
  /// **'Battery Saver'**
  String get batterySaver;

  /// No description provided for @shareDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Share diagnostics'**
  String get shareDiagnostics;

  /// No description provided for @sectionGame.
  ///
  /// In en, this message translates to:
  /// **'GAME'**
  String get sectionGame;

  /// No description provided for @sectionComfort.
  ///
  /// In en, this message translates to:
  /// **'COMFORT'**
  String get sectionComfort;

  /// No description provided for @sectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'PRIVACY'**
  String get sectionPrivacy;

  /// No description provided for @sectionMore.
  ///
  /// In en, this message translates to:
  /// **'MORE'**
  String get sectionMore;

  /// No description provided for @localSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Progress is saved on this device only. Uninstalling the app removes it; purchases come back with Restore purchases.'**
  String get localSaveNote;

  /// No description provided for @localSaveNoteSignIn.
  ///
  /// In en, this message translates to:
  /// **'Progress is saved on this device. Sign in to Google Play Games to keep it if you uninstall; purchases come back with Restore purchases.'**
  String get localSaveNoteSignIn;

  /// No description provided for @cloudSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Progress is backed up to Google Play Games; purchases come back with Restore purchases.'**
  String get cloudSaveNote;

  /// No description provided for @pipNeedsBerry.
  ///
  /// In en, this message translates to:
  /// **'Pip needs a berry!'**
  String get pipNeedsBerry;

  /// No description provided for @usedForLevel.
  ///
  /// In en, this message translates to:
  /// **'Used for this level'**
  String get usedForLevel;

  /// No description provided for @watchAdHeart.
  ///
  /// In en, this message translates to:
  /// **'Watch ad · +1 heart'**
  String get watchAdHeart;

  /// No description provided for @reviveNote.
  ///
  /// In en, this message translates to:
  /// **'The board stays as it is. Using a revive or refill gives 1 star.'**
  String get reviveNote;

  /// No description provided for @refillSemantic.
  ///
  /// In en, this message translates to:
  /// **'Heart Berry Refill for {cost} coins, {left} left'**
  String refillSemantic(Object cost, Object left);

  /// No description provided for @refillButton.
  ///
  /// In en, this message translates to:
  /// **'{cost} · Heart Berry Refill'**
  String refillButton(Object cost);

  /// No description provided for @levelFailed.
  ///
  /// In en, this message translates to:
  /// **'Level Failed!'**
  String get levelFailed;

  /// No description provided for @outOfBerries.
  ///
  /// In en, this message translates to:
  /// **'Out of heart berries. The board resets with 3 hearts.'**
  String get outOfBerries;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @levelComplete.
  ///
  /// In en, this message translates to:
  /// **'Level Complete!'**
  String get levelComplete;

  /// No description provided for @threeStarBonus.
  ///
  /// In en, this message translates to:
  /// **'3-star bonus'**
  String get threeStarBonus;

  /// No description provided for @claim2x.
  ///
  /// In en, this message translates to:
  /// **'Claim 2X · {coins} coins'**
  String claim2x(Object coins);

  /// No description provided for @treasureChest.
  ///
  /// In en, this message translates to:
  /// **'Jungle Treasure Chest!'**
  String get treasureChest;

  /// No description provided for @giftBasket.
  ///
  /// In en, this message translates to:
  /// **'Jungle Gift Basket!'**
  String get giftBasket;

  /// No description provided for @tapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get tapToOpen;

  /// No description provided for @streakSaverUpper.
  ///
  /// In en, this message translates to:
  /// **'STREAK SAVER'**
  String get streakSaverUpper;

  /// No description provided for @saveStreakTitle.
  ///
  /// In en, this message translates to:
  /// **'Save your streak?'**
  String get saveStreakTitle;

  /// No description provided for @saveStreakBody.
  ///
  /// In en, this message translates to:
  /// **'You missed 1 day. Keep your {days}-day Jungle Streak alive, and today\'s clear gives the Day {day} reward: {coins} coins{booster}.'**
  String saveStreakBody(Object booster, Object coins, Object day, Object days);

  /// No description provided for @watchAdToSave.
  ///
  /// In en, this message translates to:
  /// **'Watch ad to save'**
  String get watchAdToSave;

  /// No description provided for @saveForCoins.
  ///
  /// In en, this message translates to:
  /// **'Save for {coins} coins'**
  String saveForCoins(Object coins);

  /// No description provided for @letItReset.
  ///
  /// In en, this message translates to:
  /// **'Let it reset to Day 1'**
  String get letItReset;

  /// No description provided for @saverRule.
  ///
  /// In en, this message translates to:
  /// **'1 save per 7-day cycle. The missed day\'s reward isn\'t paid.'**
  String get saverRule;

  /// No description provided for @grandpaLevel.
  ///
  /// In en, this message translates to:
  /// **'GRANDPA TORTOISE · LEVEL {level}'**
  String grandpaLevel(Object level);

  /// No description provided for @guideLevel.
  ///
  /// In en, this message translates to:
  /// **'JUNGLE GUIDE · LEVEL {level}'**
  String guideLevel(Object level);

  /// No description provided for @newLevelBadge.
  ///
  /// In en, this message translates to:
  /// **'NEW! · LEVEL {level}'**
  String newLevelBadge(Object level);

  /// No description provided for @seeAgainGuide.
  ///
  /// In en, this message translates to:
  /// **'See it again in Settings › Jungle Guide'**
  String get seeAgainGuide;

  /// No description provided for @whenBorn.
  ///
  /// In en, this message translates to:
  /// **'When were you born?'**
  String get whenBorn;

  /// No description provided for @ageGateSub.
  ///
  /// In en, this message translates to:
  /// **'This helps us keep the game right for your age.'**
  String get ageGateSub;

  /// No description provided for @pickBirthYear.
  ///
  /// In en, this message translates to:
  /// **'Scroll to pick your birth year'**
  String get pickBirthYear;

  /// No description provided for @bornIn.
  ///
  /// In en, this message translates to:
  /// **'Born in {year}'**
  String bornIn(Object year);

  /// No description provided for @privacyTerms.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy · Terms'**
  String get privacyTerms;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @dailySubtitle.
  ///
  /// In en, this message translates to:
  /// **'{day} · Reward +{coins} coins'**
  String dailySubtitle(Object coins, Object day);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String streakDays(num days);

  /// No description provided for @saverSemantic.
  ///
  /// In en, this message translates to:
  /// **'Streak Saver, {status}'**
  String saverSemantic(Object status);

  /// No description provided for @cycleTrophy.
  ///
  /// In en, this message translates to:
  /// **'Cycle trophy'**
  String get cycleTrophy;

  /// No description provided for @playToday.
  ///
  /// In en, this message translates to:
  /// **'Play today'**
  String get playToday;

  /// No description provided for @dayShort.
  ///
  /// In en, this message translates to:
  /// **'D{day}'**
  String dayShort(Object day);

  /// No description provided for @gemsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} gems left'**
  String gemsLeft(Object count);

  /// No description provided for @tapSnakeSlide.
  ///
  /// In en, this message translates to:
  /// **'Tap a snake to slide it out'**
  String get tapSnakeSlide;

  /// No description provided for @mongooseHp.
  ///
  /// In en, this message translates to:
  /// **'Mongoose HP {hp}'**
  String mongooseHp(Object hp);

  /// No description provided for @heartsSemantic.
  ///
  /// In en, this message translates to:
  /// **'{hearts} of {max} hearts'**
  String heartsSemantic(Object hearts, Object max);

  /// No description provided for @shellShieldSuffix.
  ///
  /// In en, this message translates to:
  /// **', shell shield {count}'**
  String shellShieldSuffix(Object count);

  /// No description provided for @hammerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap a snake or rock'**
  String get hammerPrompt;

  /// No description provided for @cancelHammer.
  ///
  /// In en, this message translates to:
  /// **'Cancel hammer'**
  String get cancelHammer;

  /// No description provided for @boosterOpensAt.
  ///
  /// In en, this message translates to:
  /// **'{booster}, opens at level {level}'**
  String boosterOpensAt(Object booster, Object level);

  /// No description provided for @boosterUsed.
  ///
  /// In en, this message translates to:
  /// **'{booster}, used {used} of {cap}'**
  String boosterUsed(Object booster, Object cap, Object used);

  /// No description provided for @boosterBuyMore.
  ///
  /// In en, this message translates to:
  /// **'{booster}, buy more'**
  String boosterBuyMore(Object booster);

  /// No description provided for @boosterLeft.
  ///
  /// In en, this message translates to:
  /// **'{booster}, {count} left'**
  String boosterLeft(Object booster, Object count);

  /// No description provided for @opensAtL.
  ///
  /// In en, this message translates to:
  /// **'Opens at L{level}'**
  String opensAtL(Object level);

  /// No description provided for @buyPlus.
  ///
  /// In en, this message translates to:
  /// **'+ Buy'**
  String get buyPlus;

  /// No description provided for @inviteFriends.
  ///
  /// In en, this message translates to:
  /// **'Invite Friends'**
  String get inviteFriends;

  /// No description provided for @inviteBody.
  ///
  /// In en, this message translates to:
  /// **'Share Snakes Slither with your friends and receive 200 Coins for every friend who joins!'**
  String get inviteBody;

  /// No description provided for @plus200Coins.
  ///
  /// In en, this message translates to:
  /// **'+200 COINS'**
  String get plus200Coins;

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite link copied to clipboard! (+200 🪙)'**
  String get inviteCopied;

  /// No description provided for @shareLink.
  ///
  /// In en, this message translates to:
  /// **'Share Link'**
  String get shareLink;

  /// No description provided for @pipPlatform.
  ///
  /// In en, this message translates to:
  /// **'Pip the snake on a platform'**
  String get pipPlatform;

  /// No description provided for @allLevelsCleared.
  ///
  /// In en, this message translates to:
  /// **'All levels cleared'**
  String get allLevelsCleared;

  /// No description provided for @playLevelN.
  ///
  /// In en, this message translates to:
  /// **'Play Level {level}'**
  String playLevelN(Object level);

  /// No description provided for @moreLevelsSoon.
  ///
  /// In en, this message translates to:
  /// **'MORE LEVELS SOON'**
  String get moreLevelsSoon;

  /// No description provided for @playNow.
  ///
  /// In en, this message translates to:
  /// **'PLAY NOW'**
  String get playNow;

  /// No description provided for @levelShortDot.
  ///
  /// In en, this message translates to:
  /// **'Lv.{level}'**
  String levelShortDot(Object level);

  /// No description provided for @inviteSemantic.
  ///
  /// In en, this message translates to:
  /// **'Invite friends, earn 200 coins'**
  String get inviteSemantic;

  /// No description provided for @levelsSemantic.
  ///
  /// In en, this message translates to:
  /// **'Levels, {cleared} of {total} cleared'**
  String levelsSemantic(Object cleared, Object total);

  /// No description provided for @levels.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get levels;

  /// No description provided for @dailyPuzzleSemantic.
  ///
  /// In en, this message translates to:
  /// **'Daily Puzzle, {modifier}'**
  String dailyPuzzleSemantic(Object modifier);

  /// No description provided for @todaysPuzzle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s puzzle'**
  String get todaysPuzzle;

  /// No description provided for @unlocksAtL.
  ///
  /// In en, this message translates to:
  /// **'Unlocks at L{level}'**
  String unlocksAtL(Object level);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @wheelFreeSpinSemantic.
  ///
  /// In en, this message translates to:
  /// **'Lucky Lily Wheel, 1 free spin'**
  String get wheelFreeSpinSemantic;

  /// No description provided for @freeSpin.
  ///
  /// In en, this message translates to:
  /// **'FREE SPIN'**
  String get freeSpin;

  /// No description provided for @spin.
  ///
  /// In en, this message translates to:
  /// **'SPIN'**
  String get spin;

  /// No description provided for @highestLv.
  ///
  /// In en, this message translates to:
  /// **'Highest Lv'**
  String get highestLv;

  /// No description provided for @highestLevelCleared.
  ///
  /// In en, this message translates to:
  /// **'Highest level cleared'**
  String get highestLevelCleared;

  /// No description provided for @stars.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get stars;

  /// No description provided for @totalStars.
  ///
  /// In en, this message translates to:
  /// **'Total stars, levels 1–500'**
  String get totalStars;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streak;

  /// No description provided for @totalStreakDays.
  ///
  /// In en, this message translates to:
  /// **'Total Daily streak days'**
  String get totalStreakDays;

  /// No description provided for @leaderboards.
  ///
  /// In en, this message translates to:
  /// **'Leaderboards'**
  String get leaderboards;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @openPlayGames.
  ///
  /// In en, this message translates to:
  /// **'Open Play Games ▸'**
  String get openPlayGames;

  /// No description provided for @leaderboardsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Leaderboards unavailable'**
  String get leaderboardsUnavailable;

  /// No description provided for @rankBlurb.
  ///
  /// In en, this message translates to:
  /// **'See how you rank against players everywhere.'**
  String get rankBlurb;

  /// No description provided for @offlineRanks.
  ///
  /// In en, this message translates to:
  /// **'Your stats are saved on this device. Online ranks need Play Games or Game Center.'**
  String get offlineRanks;

  /// No description provided for @biomeBackyard.
  ///
  /// In en, this message translates to:
  /// **'Pip\'s Backyard'**
  String get biomeBackyard;

  /// No description provided for @biomeMeadow.
  ///
  /// In en, this message translates to:
  /// **'Garden Meadow'**
  String get biomeMeadow;

  /// No description provided for @biomeBamboo.
  ///
  /// In en, this message translates to:
  /// **'Bamboo Grove'**
  String get biomeBamboo;

  /// No description provided for @biomeMango.
  ///
  /// In en, this message translates to:
  /// **'Mango Orchard'**
  String get biomeMango;

  /// No description provided for @biomeSwamp.
  ///
  /// In en, this message translates to:
  /// **'Misty Swamp'**
  String get biomeSwamp;

  /// No description provided for @biomeMoonlit.
  ///
  /// In en, this message translates to:
  /// **'Moonlit Jungle'**
  String get biomeMoonlit;

  /// No description provided for @jumpToLevel.
  ///
  /// In en, this message translates to:
  /// **'Jump to Level'**
  String get jumpToLevel;

  /// No description provided for @enterLevel.
  ///
  /// In en, this message translates to:
  /// **'Enter level 1–{max}'**
  String enterLevel(Object max);

  /// No description provided for @levelMap.
  ///
  /// In en, this message translates to:
  /// **'Level Map'**
  String get levelMap;

  /// No description provided for @searchLevel.
  ///
  /// In en, this message translates to:
  /// **'Search level'**
  String get searchLevel;

  /// No description provided for @botsOn.
  ///
  /// In en, this message translates to:
  /// **'🤖 Bots ON'**
  String get botsOn;

  /// No description provided for @bots.
  ///
  /// In en, this message translates to:
  /// **'🤖 Bots'**
  String get bots;

  /// No description provided for @jumpToCurrent.
  ///
  /// In en, this message translates to:
  /// **'Jump to current level'**
  String get jumpToCurrent;

  /// No description provided for @hardLower.
  ///
  /// In en, this message translates to:
  /// **'hard'**
  String get hardLower;

  /// No description provided for @botsModeLower.
  ///
  /// In en, this message translates to:
  /// **'bots mode'**
  String get botsModeLower;

  /// No description provided for @lockedLower.
  ///
  /// In en, this message translates to:
  /// **'locked'**
  String get lockedLower;

  /// No description provided for @currentLower.
  ///
  /// In en, this message translates to:
  /// **'current'**
  String get currentLower;

  /// No description provided for @nStars.
  ///
  /// In en, this message translates to:
  /// **'{stars} stars'**
  String nStars(Object stars);

  /// No description provided for @newBadge.
  ///
  /// In en, this message translates to:
  /// **'NEW!'**
  String get newBadge;

  /// No description provided for @bestStars.
  ///
  /// In en, this message translates to:
  /// **'best {stars} of 3 stars'**
  String bestStars(Object stars);

  /// No description provided for @newLevel.
  ///
  /// In en, this message translates to:
  /// **'new level'**
  String get newLevel;

  /// No description provided for @movesParShort.
  ///
  /// In en, this message translates to:
  /// **'{moves} moves par'**
  String movesParShort(Object moves);

  /// No description provided for @noTimer.
  ///
  /// In en, this message translates to:
  /// **'no timer'**
  String get noTimer;

  /// No description provided for @botsModeUpper.
  ///
  /// In en, this message translates to:
  /// **'🤖 BOTS MODE'**
  String get botsModeUpper;

  /// No description provided for @levelStartInfo.
  ///
  /// In en, this message translates to:
  /// **'3 hearts · {moves} · tap snakes out'**
  String levelStartInfo(Object moves);

  /// No description provided for @botAutoPlay.
  ///
  /// In en, this message translates to:
  /// **'🤖 Bot Auto-Play'**
  String get botAutoPlay;

  /// No description provided for @phaseCompleteBadge.
  ///
  /// In en, this message translates to:
  /// **'PHASE 1 COMPLETE · LEVEL 500'**
  String get phaseCompleteBadge;

  /// No description provided for @gardenHero.
  ///
  /// In en, this message translates to:
  /// **'Garden Hero!'**
  String get gardenHero;

  /// No description provided for @phaseCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'You freed every snake in Phase 1, all 500 levels. The Mongoose King tipped his hat and left the garden.'**
  String get phaseCompleteBody;

  /// No description provided for @phase2Soon.
  ///
  /// In en, this message translates to:
  /// **'Phase 2 coming soon'**
  String get phase2Soon;

  /// No description provided for @replayFor3Stars.
  ///
  /// In en, this message translates to:
  /// **'Replay for 3 stars'**
  String get replayFor3Stars;

  /// No description provided for @rushSecondsTapFast.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds — tap fast!'**
  String rushSecondsTapFast(Object seconds);

  /// No description provided for @rushPerSnake.
  ///
  /// In en, this message translates to:
  /// **'+{coins} coins for every golden snake'**
  String rushPerSnake(Object coins);

  /// No description provided for @rushClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all {total} for +{bonus} bonus'**
  String rushClearAll(Object bonus, Object total);

  /// No description provided for @rushNoHearts.
  ///
  /// In en, this message translates to:
  /// **'No hearts, no boosters, no bonks'**
  String get rushNoHearts;

  /// No description provided for @rushBadgeAfter.
  ///
  /// In en, this message translates to:
  /// **'BONUS ROUND · AFTER LEVEL {level}'**
  String rushBadgeAfter(Object level);

  /// No description provided for @rushTitle.
  ///
  /// In en, this message translates to:
  /// **'Golden Slither Rush!'**
  String get rushTitle;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'START'**
  String get start;

  /// No description provided for @rushTitleUpper.
  ///
  /// In en, this message translates to:
  /// **'GOLDEN SLITHER RUSH'**
  String get rushTitleUpper;

  /// No description provided for @timeLeftLower.
  ///
  /// In en, this message translates to:
  /// **'time left'**
  String get timeLeftLower;

  /// No description provided for @snakesOut.
  ///
  /// In en, this message translates to:
  /// **'snakes out'**
  String get snakesOut;

  /// No description provided for @rushPlayHint.
  ///
  /// In en, this message translates to:
  /// **'Tap fast! No hearts, no boosters. Clear all {total} before time runs out for +{bonus}'**
  String rushPlayHint(Object bonus, Object total);

  /// No description provided for @rushSkipKeep.
  ///
  /// In en, this message translates to:
  /// **'Skip (keep {coins} coins)'**
  String rushSkipKeep(Object coins);

  /// No description provided for @rushComplete.
  ///
  /// In en, this message translates to:
  /// **'Rush complete!'**
  String get rushComplete;

  /// No description provided for @timesUp.
  ///
  /// In en, this message translates to:
  /// **'Time\'s up!'**
  String get timesUp;

  /// No description provided for @goldenSnakesOut.
  ///
  /// In en, this message translates to:
  /// **'Golden snakes out'**
  String get goldenSnakesOut;

  /// No description provided for @fullClearBonus.
  ///
  /// In en, this message translates to:
  /// **'Full clear bonus'**
  String get fullClearBonus;

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get timeLeft;

  /// No description provided for @continueToLevel.
  ///
  /// In en, this message translates to:
  /// **'Continue to Level {level}'**
  String continueToLevel(Object level);

  /// No description provided for @wheelOddsBadge.
  ///
  /// In en, this message translates to:
  /// **'LUCKY LILY WHEEL ODDS'**
  String get wheelOddsBadge;

  /// No description provided for @wheelOdds.
  ///
  /// In en, this message translates to:
  /// **'Lucky Lily Wheel odds'**
  String get wheelOdds;

  /// No description provided for @privacyChoices.
  ///
  /// In en, this message translates to:
  /// **'Privacy choices'**
  String get privacyChoices;

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @coinPacks.
  ///
  /// In en, this message translates to:
  /// **'Coin packs'**
  String get coinPacks;

  /// No description provided for @starterAndVip.
  ///
  /// In en, this message translates to:
  /// **'Starter Pack and VIP No-Ads Pass'**
  String get starterAndVip;

  /// No description provided for @freeCoins.
  ///
  /// In en, this message translates to:
  /// **'Free +{coins} coins'**
  String freeCoins(Object coins);

  /// No description provided for @watchAdLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad · {left} left today'**
  String watchAdLeftToday(Object left);

  /// No description provided for @watch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get watch;

  /// No description provided for @shopFooter.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases · Terms · Privacy'**
  String get shopFooter;

  /// No description provided for @vipActiveThanks.
  ///
  /// In en, this message translates to:
  /// **'Active · thank you!'**
  String get vipActiveThanks;

  /// No description provided for @vipBlurb.
  ///
  /// In en, this message translates to:
  /// **'No interstitial or banner ads · rewarded ads stay optional'**
  String get vipBlurb;

  /// No description provided for @storeReadyLater.
  ///
  /// In en, this message translates to:
  /// **'{what} will appear here when the store is ready.'**
  String storeReadyLater(Object what);

  /// No description provided for @tabBoosters.
  ///
  /// In en, this message translates to:
  /// **'Boosters'**
  String get tabBoosters;

  /// No description provided for @tabCoins.
  ///
  /// In en, this message translates to:
  /// **'Coins'**
  String get tabCoins;

  /// No description provided for @tabOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get tabOffers;

  /// No description provided for @boosterUnlocksAt.
  ///
  /// In en, this message translates to:
  /// **'{booster}, unlocks at level {level}'**
  String boosterUnlocksAt(Object booster, Object level);

  /// No description provided for @vipTagline.
  ///
  /// In en, this message translates to:
  /// **'Play the garden without interruptions'**
  String get vipTagline;

  /// No description provided for @noBannerAds.
  ///
  /// In en, this message translates to:
  /// **'No banner ads'**
  String get noBannerAds;

  /// No description provided for @noInterstitials.
  ///
  /// In en, this message translates to:
  /// **'No interstitial ads between levels'**
  String get noInterstitials;

  /// No description provided for @rewardedOptional.
  ///
  /// In en, this message translates to:
  /// **'Rewarded ads stay optional (revive, 2X, free coins)'**
  String get rewardedOptional;

  /// No description provided for @vipRenewal.
  ///
  /// In en, this message translates to:
  /// **'Auto-renews every month until you cancel. Cancel anytime in your store\'s subscriptions. If it ends, ads come back.'**
  String get vipRenewal;

  /// No description provided for @vipActive.
  ///
  /// In en, this message translates to:
  /// **'VIP active'**
  String get vipActive;

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @restoreTermsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Restore · Terms · Privacy'**
  String get restoreTermsPrivacy;

  /// No description provided for @starterBadge.
  ///
  /// In en, this message translates to:
  /// **'{time} left · one time only'**
  String starterBadge(Object time);

  /// No description provided for @starterTagline.
  ///
  /// In en, this message translates to:
  /// **'A head start for your jungle adventure'**
  String get starterTagline;

  /// No description provided for @starterAlsoInShop.
  ///
  /// In en, this message translates to:
  /// **'Also in Shop → Offers until the timer ends.'**
  String get starterAlsoInShop;

  /// No description provided for @showPrizeOdds.
  ///
  /// In en, this message translates to:
  /// **'Show prize odds'**
  String get showPrizeOdds;

  /// No description provided for @clockOff.
  ///
  /// In en, this message translates to:
  /// **'Your clock seems off — jungle time will return soon'**
  String get clockOff;

  /// No description provided for @youWon.
  ///
  /// In en, this message translates to:
  /// **'You won {prize}!'**
  String youWon(Object prize);

  /// No description provided for @freeSpinUsed.
  ///
  /// In en, this message translates to:
  /// **'Free spin used today'**
  String get freeSpinUsed;

  /// No description provided for @spinFree.
  ///
  /// In en, this message translates to:
  /// **'SPIN FREE'**
  String get spinFree;

  /// No description provided for @watchAdSpinSemantic.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad to spin again'**
  String get watchAdSpinSemantic;

  /// No description provided for @comeBackTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow'**
  String get comeBackTomorrow;

  /// No description provided for @watchAdSpinAgain.
  ///
  /// In en, this message translates to:
  /// **'Watch ad · spin again (1 left)'**
  String get watchAdSpinAgain;

  /// No description provided for @wheelRule.
  ///
  /// In en, this message translates to:
  /// **'1 free spin a day · spins can\'t be bought'**
  String get wheelRule;

  /// No description provided for @prizeOdds.
  ///
  /// In en, this message translates to:
  /// **'Prize odds'**
  String get prizeOdds;

  /// No description provided for @dontGiveUp.
  ///
  /// In en, this message translates to:
  /// **'Don\'t give up!'**
  String get dontGiveUp;

  /// No description provided for @wheelOddsNote.
  ///
  /// In en, this message translates to:
  /// **'Slices look the same size, but these chances are the real ones. Spins can\'t be bought.'**
  String get wheelOddsNote;

  /// No description provided for @badgePopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get badgePopular;

  /// No description provided for @badgeBestValue.
  ///
  /// In en, this message translates to:
  /// **'Best Value'**
  String get badgeBestValue;

  /// No description provided for @heartBonk.
  ///
  /// In en, this message translates to:
  /// **'Bonk = −1 heart berry'**
  String get heartBonk;

  /// No description provided for @heartCounter.
  ///
  /// In en, this message translates to:
  /// **'Counter at 0 = −1 heart berry'**
  String get heartCounter;

  /// No description provided for @m001Name.
  ///
  /// In en, this message translates to:
  /// **'Garden Rock'**
  String get m001Name;

  /// No description provided for @m001Rule.
  ///
  /// In en, this message translates to:
  /// **'A rock blocks any snake that heads into it. Clear the other snakes first, or slither around it.'**
  String get m001Rule;

  /// No description provided for @m002Name.
  ///
  /// In en, this message translates to:
  /// **'Fallen Log'**
  String get m002Name;

  /// No description provided for @m002Rule.
  ///
  /// In en, this message translates to:
  /// **'A long log blocks every lane that crosses it. The Hammer can smash the whole log.'**
  String get m002Rule;

  /// No description provided for @m003Name.
  ///
  /// In en, this message translates to:
  /// **'Frost Coil'**
  String get m003Name;

  /// No description provided for @m003Rule.
  ///
  /// In en, this message translates to:
  /// **'A frozen snake thaws after its number of neighbours slither out.'**
  String get m003Rule;

  /// No description provided for @m004Name.
  ///
  /// In en, this message translates to:
  /// **'Bamboo Cage & Key'**
  String get m004Name;

  /// No description provided for @m004Rule.
  ///
  /// In en, this message translates to:
  /// **'The cage opens when the snake carrying the matching key leaves.'**
  String get m004Rule;

  /// No description provided for @m005Name.
  ///
  /// In en, this message translates to:
  /// **'Flower Gate'**
  String get m005Name;

  /// No description provided for @m005Rule.
  ///
  /// In en, this message translates to:
  /// **'Only snakes of the flower\'s colour may pass through.'**
  String get m005Rule;

  /// No description provided for @m006Name.
  ///
  /// In en, this message translates to:
  /// **'Bamboo One-Way'**
  String get m006Name;

  /// No description provided for @m006Rule.
  ///
  /// In en, this message translates to:
  /// **'Pass only in the arrow\'s direction.'**
  String get m006Rule;

  /// No description provided for @m007Name.
  ///
  /// In en, this message translates to:
  /// **'Lotus Bud Gate'**
  String get m007Name;

  /// No description provided for @m007Rule.
  ///
  /// In en, this message translates to:
  /// **'The bud opens for good after its number of moves.'**
  String get m007Rule;

  /// No description provided for @m008Name.
  ///
  /// In en, this message translates to:
  /// **'Rabbit Burrows'**
  String get m008Name;

  /// No description provided for @m008Rule.
  ///
  /// In en, this message translates to:
  /// **'Go in one burrow, come out of its twin, same direction.'**
  String get m008Rule;

  /// No description provided for @m009Name.
  ///
  /// In en, this message translates to:
  /// **'Branch Lever & Twig Gates'**
  String get m009Name;

  /// No description provided for @m009Rule.
  ///
  /// In en, this message translates to:
  /// **'Tap the lever to open or close every linked twig gate. It costs 1 move.'**
  String get m009Rule;

  /// No description provided for @m010Name.
  ///
  /// In en, this message translates to:
  /// **'Jungle Mist'**
  String get m010Name;

  /// No description provided for @m010Rule.
  ///
  /// In en, this message translates to:
  /// **'Snakes under the mist are hidden. A snake touching the mist clears it when it leaves.'**
  String get m010Rule;

  /// No description provided for @m011Name.
  ///
  /// In en, this message translates to:
  /// **'Vine-Tied Twins'**
  String get m011Name;

  /// No description provided for @m011Rule.
  ///
  /// In en, this message translates to:
  /// **'Tap one twin and both slither. If either is blocked, both bonk.'**
  String get m011Rule;

  /// No description provided for @m012Name.
  ///
  /// In en, this message translates to:
  /// **'Sleepy Python'**
  String get m012Name;

  /// No description provided for @m012Rule.
  ///
  /// In en, this message translates to:
  /// **'The first tap wakes it up (1 move). The next tap slithers it out.'**
  String get m012Rule;

  /// No description provided for @m013Name.
  ///
  /// In en, this message translates to:
  /// **'Spinning Lilypad'**
  String get m013Name;

  /// No description provided for @m013Rule.
  ///
  /// In en, this message translates to:
  /// **'Tap the snake\'s head to turn it a quarter turn clockwise (1 move).'**
  String get m013Rule;

  /// No description provided for @m014Name.
  ///
  /// In en, this message translates to:
  /// **'Mushroom Bumper'**
  String get m014Name;

  /// No description provided for @m014Rule.
  ///
  /// In en, this message translates to:
  /// **'Lanes bounce off the mushroom at a right angle.'**
  String get m014Rule;

  /// No description provided for @m015Name.
  ///
  /// In en, this message translates to:
  /// **'Root Bridge'**
  String get m015Name;

  /// No description provided for @m015Rule.
  ///
  /// In en, this message translates to:
  /// **'Snakes can cross under the bridge in the other direction.'**
  String get m015Rule;

  /// No description provided for @m016Name.
  ///
  /// In en, this message translates to:
  /// **'Termite Mound'**
  String get m016Name;

  /// No description provided for @m016Rule.
  ///
  /// In en, this message translates to:
  /// **'Every snake that slithers past it knocks off 1 HP. At 0 it crumbles.'**
  String get m016Rule;

  /// No description provided for @m017Name.
  ///
  /// In en, this message translates to:
  /// **'Restless Caterpillar'**
  String get m017Name;

  /// No description provided for @m017Rule.
  ///
  /// In en, this message translates to:
  /// **'Get it out before its counter runs out, or lose a heart berry.'**
  String get m017Rule;

  /// No description provided for @m018Name.
  ///
  /// In en, this message translates to:
  /// **'Fern Fork Switch'**
  String get m018Name;

  /// No description provided for @m018Rule.
  ///
  /// In en, this message translates to:
  /// **'Lanes turn left or right here. Tap the switch to flip it (1 move).'**
  String get m018Rule;

  /// No description provided for @m019Name.
  ///
  /// In en, this message translates to:
  /// **'Mossy Pressure Stone'**
  String get m019Name;

  /// No description provided for @m019Rule.
  ///
  /// In en, this message translates to:
  /// **'Its gate stays open only while a snake lies on the stone.'**
  String get m019Rule;

  /// No description provided for @m020Name.
  ///
  /// In en, this message translates to:
  /// **'Home Burrow'**
  String get m020Name;

  /// No description provided for @m020Rule.
  ///
  /// In en, this message translates to:
  /// **'A hole in the garden: any snake whose lane reaches it slithers home.'**
  String get m020Rule;

  /// No description provided for @m021Name.
  ///
  /// In en, this message translates to:
  /// **'Phantom Snake'**
  String get m021Name;

  /// No description provided for @m021Rule.
  ///
  /// In en, this message translates to:
  /// **'Solid on even moves, a see-through ghost on odd moves.'**
  String get m021Rule;

  /// No description provided for @m022Name.
  ///
  /// In en, this message translates to:
  /// **'Reverse Slither'**
  String get m022Name;

  /// No description provided for @m022Rule.
  ///
  /// In en, this message translates to:
  /// **'This snake leaves tail first. Follow the arrow on its tail.'**
  String get m022Rule;

  /// No description provided for @m023Name.
  ///
  /// In en, this message translates to:
  /// **'Two-Headed Hydra'**
  String get m023Name;

  /// No description provided for @m023Rule.
  ///
  /// In en, this message translates to:
  /// **'Two heads! Tap near the end you want it to leave from.'**
  String get m023Rule;

  /// No description provided for @m024Name.
  ///
  /// In en, this message translates to:
  /// **'Giant Anaconda'**
  String get m024Name;

  /// No description provided for @m024Rule.
  ///
  /// In en, this message translates to:
  /// **'A wide snake needs a lane two cells wide.'**
  String get m024Rule;

  /// No description provided for @m025Name.
  ///
  /// In en, this message translates to:
  /// **'Patrolling Beetle'**
  String get m025Name;

  /// No description provided for @m025Rule.
  ///
  /// In en, this message translates to:
  /// **'The beetle walks its loop one step every move and blocks lanes.'**
  String get m025Rule;

  /// No description provided for @m026Name.
  ///
  /// In en, this message translates to:
  /// **'Jungle Gems'**
  String get m026Name;

  /// No description provided for @m026Rule.
  ///
  /// In en, this message translates to:
  /// **'Collect every gem by slithering over it to win.'**
  String get m026Rule;

  /// No description provided for @m027Name.
  ///
  /// In en, this message translates to:
  /// **'Creeping Vine'**
  String get m027Name;

  /// No description provided for @m027Rule.
  ///
  /// In en, this message translates to:
  /// **'The vine grows a cell every few moves. The Hammer cuts a cell.'**
  String get m027Rule;

  /// No description provided for @m028Name.
  ///
  /// In en, this message translates to:
  /// **'Hatch Order Snakes'**
  String get m028Name;

  /// No description provided for @m028Rule.
  ///
  /// In en, this message translates to:
  /// **'Numbered snakes leave in order: 1, then 2, then 3.'**
  String get m028Rule;

  /// No description provided for @m029Name.
  ///
  /// In en, this message translates to:
  /// **'Hedge Border'**
  String get m029Name;

  /// No description provided for @m029Rule.
  ///
  /// In en, this message translates to:
  /// **'No snake can leave through a hedge on the edge.'**
  String get m029Rule;

  /// No description provided for @m030Name.
  ///
  /// In en, this message translates to:
  /// **'Flower Arch Exit'**
  String get m030Name;

  /// No description provided for @m030Rule.
  ///
  /// In en, this message translates to:
  /// **'Only snakes of the arch\'s colour may leave through it.'**
  String get m030Rule;

  /// No description provided for @m031Name.
  ///
  /// In en, this message translates to:
  /// **'Closing Hedge Gap'**
  String get m031Name;

  /// No description provided for @m031Rule.
  ///
  /// In en, this message translates to:
  /// **'The gap in the hedge closes for good after its number of moves.'**
  String get m031Rule;

  /// No description provided for @m032Name.
  ///
  /// In en, this message translates to:
  /// **'Canopy & Ground'**
  String get m032Name;

  /// No description provided for @m032Rule.
  ///
  /// In en, this message translates to:
  /// **'Snakes up in the canopy cover the ones below. Free the top first.'**
  String get m032Rule;

  /// No description provided for @m033Name.
  ///
  /// In en, this message translates to:
  /// **'Petal Cage'**
  String get m033Name;

  /// No description provided for @m033Rule.
  ///
  /// In en, this message translates to:
  /// **'The caged snake is free once every other snake of the cage\'s colour is gone.'**
  String get m033Rule;

  /// No description provided for @m034Name.
  ///
  /// In en, this message translates to:
  /// **'Whirl Stump'**
  String get m034Name;

  /// No description provided for @m034Rule.
  ///
  /// In en, this message translates to:
  /// **'Tap the stump\'s centre to turn everything inside a quarter turn (1 move).'**
  String get m034Rule;

  /// No description provided for @m035Name.
  ///
  /// In en, this message translates to:
  /// **'Mama Snake'**
  String get m035Name;

  /// No description provided for @m035Rule.
  ///
  /// In en, this message translates to:
  /// **'When Mama leaves, a baby hatches from the eggs as soon as they are clear.'**
  String get m035Rule;

  /// No description provided for @m036Name.
  ///
  /// In en, this message translates to:
  /// **'Hungry Caterpillar'**
  String get m036Name;

  /// No description provided for @m036Rule.
  ///
  /// In en, this message translates to:
  /// **'It only leaves if its lane passes a berry. No berry = bonk.'**
  String get m036Rule;

  /// No description provided for @m037Name.
  ///
  /// In en, this message translates to:
  /// **'Sticky Swamp Mud'**
  String get m037Name;

  /// No description provided for @m037Rule.
  ///
  /// In en, this message translates to:
  /// **'A snake that slides into mud stops there. Tap again to pull it out.'**
  String get m037Rule;

  /// No description provided for @m038Name.
  ///
  /// In en, this message translates to:
  /// **'Bouncy Fern Pad'**
  String get m038Name;

  /// No description provided for @m038Rule.
  ///
  /// In en, this message translates to:
  /// **'The lane hops over the next cell. It can hop a rock, never a snake.'**
  String get m038Rule;

  /// No description provided for @m039Name.
  ///
  /// In en, this message translates to:
  /// **'Pond Twins'**
  String get m039Name;

  /// No description provided for @m039Rule.
  ///
  /// In en, this message translates to:
  /// **'Tap one and its mirror twin slithers too. Both lanes must be clear.'**
  String get m039Rule;

  /// No description provided for @m040Name.
  ///
  /// In en, this message translates to:
  /// **'Jungle Night'**
  String get m040Name;

  /// No description provided for @m040Rule.
  ///
  /// In en, this message translates to:
  /// **'It\'s dark! Only the last snake you moved glows. Hold a snake to light its path.'**
  String get m040Rule;

  /// No description provided for @m041Name.
  ///
  /// In en, this message translates to:
  /// **'Chameleon Snake'**
  String get m041Name;

  /// No description provided for @m041Rule.
  ///
  /// In en, this message translates to:
  /// **'Its colour changes every move: red, green, blue…'**
  String get m041Rule;

  /// No description provided for @m042Name.
  ///
  /// In en, this message translates to:
  /// **'Dry Twig Bridge'**
  String get m042Name;

  /// No description provided for @m042Rule.
  ///
  /// In en, this message translates to:
  /// **'One snake may cross, then it snaps into a blocker.'**
  String get m042Rule;

  /// No description provided for @m043Name.
  ///
  /// In en, this message translates to:
  /// **'Big Knot Cage'**
  String get m043Name;

  /// No description provided for @m043Rule.
  ///
  /// In en, this message translates to:
  /// **'Needs every key snake to leave before it opens.'**
  String get m043Rule;

  /// No description provided for @m044Name.
  ///
  /// In en, this message translates to:
  /// **'Twisty Burrow'**
  String get m044Name;

  /// No description provided for @m044Rule.
  ///
  /// In en, this message translates to:
  /// **'Go in one burrow and come out of its twin facing a new way.'**
  String get m044Rule;

  /// No description provided for @m045Name.
  ///
  /// In en, this message translates to:
  /// **'Root Gear Lever'**
  String get m045Name;

  /// No description provided for @m045Rule.
  ///
  /// In en, this message translates to:
  /// **'One tap turns every linked lilypad a quarter turn (1 move).'**
  String get m045Rule;

  /// No description provided for @m046Name.
  ///
  /// In en, this message translates to:
  /// **'Tail-Biter Loop'**
  String get m046Name;

  /// No description provided for @m046Rule.
  ///
  /// In en, this message translates to:
  /// **'This snake bites its tail until its key snake leaves.'**
  String get m046Rule;

  /// No description provided for @m047Name.
  ///
  /// In en, this message translates to:
  /// **'Growing Caterpillar'**
  String get m047Name;

  /// No description provided for @m047Rule.
  ///
  /// In en, this message translates to:
  /// **'Its tail grows a cell every few moves. Hurry!'**
  String get m047Rule;

  /// No description provided for @m048Name.
  ///
  /// In en, this message translates to:
  /// **'Snake Parade'**
  String get m048Name;

  /// No description provided for @m048Rule.
  ///
  /// In en, this message translates to:
  /// **'Tap one and every parade snake of that colour slithers together.'**
  String get m048Rule;

  /// No description provided for @m049Name.
  ///
  /// In en, this message translates to:
  /// **'Grumpy Mongoose'**
  String get m049Name;

  /// No description provided for @m049Rule.
  ///
  /// In en, this message translates to:
  /// **'Each linked snake that leaves takes 1 HP. At 0 the mongoose leaves in a puff of leaves.'**
  String get m049Rule;

  /// No description provided for @tip1TapTitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a snake to slither out!'**
  String get tip1TapTitle;

  /// No description provided for @tip1TapBody.
  ///
  /// In en, this message translates to:
  /// **'Only the glowing snake can be tapped right now.'**
  String get tip1TapBody;

  /// No description provided for @tip2BonkTitle.
  ///
  /// In en, this message translates to:
  /// **'Ouch! A bonk costs 1 Heart Berry.'**
  String get tip2BonkTitle;

  /// No description provided for @tip2BonkBody.
  ///
  /// In en, this message translates to:
  /// **'A snake bonks when something is in its way. Free the snake in front first.'**
  String get tip2BonkBody;

  /// No description provided for @tip2OrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Order matters'**
  String get tip2OrderTitle;

  /// No description provided for @tip2OrderBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the snake with a clear path first, then the others can follow.'**
  String get tip2OrderBody;

  /// No description provided for @tip3HintTitle.
  ///
  /// In en, this message translates to:
  /// **'Stuck? Ask the Glow Firefly'**
  String get tip3HintTitle;

  /// No description provided for @tip3HintBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the Firefly and it lights up the next snake to move. Here are 3 free!'**
  String get tip3HintBody;

  /// No description provided for @tip4HeartsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Heart Berries'**
  String get tip4HeartsTitle;

  /// No description provided for @tip4HeartsBody.
  ///
  /// In en, this message translates to:
  /// **'You have 3 per try. Run out and you get a Second Chance to keep going.'**
  String get tip4HeartsBody;

  /// No description provided for @tip5PreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Peek before you tap'**
  String get tip5PreviewTitle;

  /// No description provided for @tip5PreviewBody.
  ///
  /// In en, this message translates to:
  /// **'Press and hold a snake to see its path: green is clear, red is blocked. It\'s free!'**
  String get tip5PreviewBody;

  /// No description provided for @tip6AnywhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere on a snake'**
  String get tip6AnywhereTitle;

  /// No description provided for @tip6AnywhereBody.
  ///
  /// In en, this message translates to:
  /// **'Head, middle or tail, any part works. Caterpillars slither the same way!'**
  String get tip6AnywhereBody;

  /// No description provided for @tip7MovesTitle.
  ///
  /// In en, this message translates to:
  /// **'Count your moves'**
  String get tip7MovesTitle;

  /// No description provided for @tip7MovesBody.
  ///
  /// In en, this message translates to:
  /// **'Every slither and every bonk is one move. Peeking is free.'**
  String get tip7MovesBody;

  /// No description provided for @tip8CurvyTitle.
  ///
  /// In en, this message translates to:
  /// **'Curvy snakes'**
  String get tip8CurvyTitle;

  /// No description provided for @tip8CurvyBody.
  ///
  /// In en, this message translates to:
  /// **'A curvy snake still leaves head first, straight ahead. Plan the order!'**
  String get tip8CurvyBody;

  /// No description provided for @tip9AheadTitle.
  ///
  /// In en, this message translates to:
  /// **'Think ahead'**
  String get tip9AheadTitle;

  /// No description provided for @tip9AheadBody.
  ///
  /// In en, this message translates to:
  /// **'Free the snake that unblocks the most others first.'**
  String get tip9AheadBody;

  /// No description provided for @tip10GiftTitle.
  ///
  /// In en, this message translates to:
  /// **'A gift awaits!'**
  String get tip10GiftTitle;

  /// No description provided for @tip10GiftBody.
  ///
  /// In en, this message translates to:
  /// **'Finish this level to open your first Jungle Gift Basket.'**
  String get tip10GiftBody;

  /// No description provided for @tipShieldTitle.
  ///
  /// In en, this message translates to:
  /// **'New: Safety Shell Shield'**
  String get tipShieldTitle;

  /// No description provided for @tipShieldBody.
  ///
  /// In en, this message translates to:
  /// **'It blocks your next 2 bonks, so no heart berry is lost. Here\'s 1 free!'**
  String get tipShieldBody;

  /// No description provided for @tipHammerTitle.
  ///
  /// In en, this message translates to:
  /// **'New: Magic Stone Hammer'**
  String get tipHammerTitle;

  /// No description provided for @tipHammerBody.
  ///
  /// In en, this message translates to:
  /// **'Tap it, then tap a snake or a rock to smash it away. Here\'s 1 free!'**
  String get tipHammerBody;

  /// No description provided for @failTip1.
  ///
  /// In en, this message translates to:
  /// **'Tip: hold a snake to preview its path'**
  String get failTip1;

  /// No description provided for @failTip2.
  ///
  /// In en, this message translates to:
  /// **'Tip: free the snake that blocks the most others first'**
  String get failTip2;

  /// No description provided for @failTip3.
  ///
  /// In en, this message translates to:
  /// **'Tip: the Glow Firefly shows the next safe move'**
  String get failTip3;

  /// No description provided for @failTip4.
  ///
  /// In en, this message translates to:
  /// **'Tip: the Safety Shell Shield blocks your next 2 bonks'**
  String get failTip4;

  /// No description provided for @failTip5.
  ///
  /// In en, this message translates to:
  /// **'Tip: a curvy snake still leaves straight from its head'**
  String get failTip5;

  /// No description provided for @failTip6.
  ///
  /// In en, this message translates to:
  /// **'Tip: Retry is always free'**
  String get failTip6;

  /// No description provided for @modClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get modClassic;

  /// No description provided for @modClassicDesc.
  ///
  /// In en, this message translates to:
  /// **'Standard rules; clear all snakes.'**
  String get modClassicDesc;

  /// No description provided for @modParMoves.
  ///
  /// In en, this message translates to:
  /// **'Par Moves'**
  String get modParMoves;

  /// No description provided for @modParMovesDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish within par moves for 3 stars!'**
  String get modParMovesDesc;

  /// No description provided for @modOneHeart.
  ///
  /// In en, this message translates to:
  /// **'One Heart'**
  String get modOneHeart;

  /// No description provided for @modOneHeartDesc.
  ///
  /// In en, this message translates to:
  /// **'Only 1 heart! Tread carefully.'**
  String get modOneHeartDesc;

  /// No description provided for @modFogDay.
  ///
  /// In en, this message translates to:
  /// **'Fog Day'**
  String get modFogDay;

  /// No description provided for @modFogDayDesc.
  ///
  /// In en, this message translates to:
  /// **'Jungle mist covers parts of the board.'**
  String get modFogDayDesc;

  /// No description provided for @modKeyHunt.
  ///
  /// In en, this message translates to:
  /// **'Key Hunt'**
  String get modKeyHunt;

  /// No description provided for @modKeyHuntDesc.
  ///
  /// In en, this message translates to:
  /// **'Collect keys to open bamboo cages.'**
  String get modKeyHuntDesc;

  /// No description provided for @modBigBoard.
  ///
  /// In en, this message translates to:
  /// **'Big Board'**
  String get modBigBoard;

  /// No description provided for @modBigBoardDesc.
  ///
  /// In en, this message translates to:
  /// **'An expanded garden grid.'**
  String get modBigBoardDesc;

  /// No description provided for @modMiniBoss.
  ///
  /// In en, this message translates to:
  /// **'Mini Boss'**
  String get modMiniBoss;

  /// No description provided for @modMiniBossDesc.
  ///
  /// In en, this message translates to:
  /// **'Grumpy Mongoose blocks the paths.'**
  String get modMiniBossDesc;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// No description provided for @stuckTitle.
  ///
  /// In en, this message translates to:
  /// **'The snakes are stuck'**
  String get stuckTitle;

  /// No description provided for @stuckSub.
  ///
  /// In en, this message translates to:
  /// **'No heart lost, and this is not a fail'**
  String get stuckSub;

  /// No description provided for @stuckBody.
  ///
  /// In en, this message translates to:
  /// **'From here, no order of moves can clear the garden. Start this level again with full hearts.'**
  String get stuckBody;

  /// No description provided for @stuckRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart level'**
  String get stuckRestart;

  /// No description provided for @hintNoSolution.
  ///
  /// In en, this message translates to:
  /// **'No way out from here. Try Restart.'**
  String get hintNoSolution;

  /// No description provided for @notEnoughCoins.
  ///
  /// In en, this message translates to:
  /// **'Not enough coins'**
  String get notEnoughCoins;

  /// No description provided for @restartConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restart this level?'**
  String get restartConfirm;

  /// No description provided for @levelUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Level unavailable'**
  String get levelUnavailable;

  /// No description provided for @plusOneBooster.
  ///
  /// In en, this message translates to:
  /// **' + 1 {booster}'**
  String plusOneBooster(Object booster);

  /// No description provided for @oneBooster.
  ///
  /// In en, this message translates to:
  /// **'1 {booster}'**
  String oneBooster(Object booster);

  /// No description provided for @tomorrowReward.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: Day {day} · {coins} coins{booster}'**
  String tomorrowReward(Object booster, Object coins, Object day);

  /// No description provided for @adFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play rewarded ad.'**
  String get adFailed;

  /// No description provided for @saverOfferTap.
  ///
  /// In en, this message translates to:
  /// **'Offer waiting · Tap'**
  String get saverOfferTap;

  /// No description provided for @saverUsedCycle.
  ///
  /// In en, this message translates to:
  /// **'Used this cycle'**
  String get saverUsedCycle;

  /// No description provided for @saverAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available · 1/cycle'**
  String get saverAvailable;

  /// No description provided for @wheelHint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get wheelHint;

  /// No description provided for @wheelShield.
  ///
  /// In en, this message translates to:
  /// **'Shield'**
  String get wheelShield;

  /// No description provided for @wheelHammer.
  ///
  /// In en, this message translates to:
  /// **'Hammer'**
  String get wheelHammer;

  /// No description provided for @purchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed. Please try again.'**
  String get purchaseFailed;

  /// No description provided for @purchasesRestored.
  ///
  /// In en, this message translates to:
  /// **'Purchases restored'**
  String get purchasesRestored;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore purchases. Check your connection.'**
  String get restoreFailed;

  /// No description provided for @waitingStore.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the store…'**
  String get waitingStore;

  /// No description provided for @purchasePending.
  ///
  /// In en, this message translates to:
  /// **'Your purchase will arrive once it is verified.'**
  String get purchasePending;

  /// No description provided for @purchaseUnverified.
  ///
  /// In en, this message translates to:
  /// **'This purchase could not be verified.'**
  String get purchaseUnverified;

  /// No description provided for @thankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you!'**
  String get thankYou;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report {id} sent. Quote this ID if you contact support.'**
  String reportSent(Object id);

  /// No description provided for @reportCopiedStore.
  ///
  /// In en, this message translates to:
  /// **'Report {id} copied. Paste it in a message from the store page.'**
  String reportCopiedStore(Object id);

  /// No description provided for @reportCopiedNoLog.
  ///
  /// In en, this message translates to:
  /// **'Report {id} copied. Turn on Share diagnostics to add the log.'**
  String reportCopiedNoLog(Object id);

  /// No description provided for @loadingWord.
  ///
  /// In en, this message translates to:
  /// **'LOADING'**
  String get loadingWord;

  /// No description provided for @freeSpinTile.
  ///
  /// In en, this message translates to:
  /// **'Free spin'**
  String get freeSpinTile;

  /// No description provided for @dailyTile.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get dailyTile;

  /// No description provided for @spinTile.
  ///
  /// In en, this message translates to:
  /// **'Spin'**
  String get spinTile;

  /// No description provided for @hardLevelTip.
  ///
  /// In en, this message translates to:
  /// **'Hard level! Plan before you tap'**
  String get hardLevelTip;

  /// No description provided for @blockedTip.
  ///
  /// In en, this message translates to:
  /// **'Red means the path is blocked'**
  String get blockedTip;

  /// No description provided for @hintTip.
  ///
  /// In en, this message translates to:
  /// **'Tap the glowing snake'**
  String get hintTip;

  /// No description provided for @gemsProgress.
  ///
  /// In en, this message translates to:
  /// **'{left} gems left'**
  String gemsProgress(int left);

  /// No description provided for @boardTip31.
  ///
  /// In en, this message translates to:
  /// **'Free a neighbour to melt the ice'**
  String get boardTip31;

  /// No description provided for @boardTip41.
  ///
  /// In en, this message translates to:
  /// **'Free the key snake to open its cage'**
  String get boardTip41;

  /// No description provided for @boardTip61.
  ///
  /// In en, this message translates to:
  /// **'Snakes cross only along the arrow'**
  String get boardTip61;

  /// No description provided for @boardTip81.
  ///
  /// In en, this message translates to:
  /// **'In one burrow, out of its twin'**
  String get boardTip81;

  /// No description provided for @boardTip91.
  ///
  /// In en, this message translates to:
  /// **'Tap the lever to open the gate'**
  String get boardTip91;

  /// No description provided for @boardTip101.
  ///
  /// In en, this message translates to:
  /// **'Free a snake beside the mist'**
  String get boardTip101;

  /// No description provided for @boardTip131.
  ///
  /// In en, this message translates to:
  /// **'Tap the lilypad to turn its snake'**
  String get boardTip131;

  /// No description provided for @boardTip161.
  ///
  /// In en, this message translates to:
  /// **'Slide past a mound to crack it'**
  String get boardTip161;

  /// No description provided for @boardTip191.
  ///
  /// In en, this message translates to:
  /// **'This snake holds the gate open'**
  String get boardTip191;

  /// No description provided for @boardTip251.
  ///
  /// In en, this message translates to:
  /// **'The beetle takes one step each move'**
  String get boardTip251;

  /// No description provided for @boardTip261.
  ///
  /// In en, this message translates to:
  /// **'Slide over every gem to win'**
  String get boardTip261;

  /// No description provided for @boardTip291.
  ///
  /// In en, this message translates to:
  /// **'No way out through the hedge'**
  String get boardTip291;

  /// No description provided for @boardTip321.
  ///
  /// In en, this message translates to:
  /// **'Free the top snakes first'**
  String get boardTip321;

  /// No description provided for @boardTip341.
  ///
  /// In en, this message translates to:
  /// **'Tap the stump to turn its snakes'**
  String get boardTip341;

  /// No description provided for @boardTip351.
  ///
  /// In en, this message translates to:
  /// **'A baby snake hatches in the nest'**
  String get boardTip351;

  /// No description provided for @boardTip401.
  ///
  /// In en, this message translates to:
  /// **'Light follows your last snake'**
  String get boardTip401;

  /// No description provided for @boardTip491.
  ///
  /// In en, this message translates to:
  /// **'Free the linked snakes to tire him'**
  String get boardTip491;

  /// No description provided for @boardTip500.
  ///
  /// In en, this message translates to:
  /// **'Beat the Mongoose King!'**
  String get boardTip500;

  /// No description provided for @trophyBronze.
  ///
  /// In en, this message translates to:
  /// **'🥉 Bronze Coil'**
  String get trophyBronze;

  /// No description provided for @trophySilver.
  ///
  /// In en, this message translates to:
  /// **'🥈 Silver Coil'**
  String get trophySilver;

  /// No description provided for @trophyGold.
  ///
  /// In en, this message translates to:
  /// **'🥇 Gold Coil'**
  String get trophyGold;

  /// No description provided for @trophyPlatinum.
  ///
  /// In en, this message translates to:
  /// **'💎 Platinum Coil'**
  String get trophyPlatinum;

  /// No description provided for @trophyDiamond.
  ///
  /// In en, this message translates to:
  /// **'👑 Diamond Coil'**
  String get trophyDiamond;

  /// No description provided for @hoursMinutesLeft.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m left'**
  String hoursMinutesLeft(int hours, int minutes);

  /// No description provided for @hoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} m'**
  String hoursMinutes(int hours, int minutes);

  /// No description provided for @leaderboardError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load global leaderboard.'**
  String get leaderboardError;

  /// No description provided for @leaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No scores yet. Clear a level to claim #1!'**
  String get leaderboardEmpty;

  /// No description provided for @yourRank.
  ///
  /// In en, this message translates to:
  /// **'Your Rank'**
  String get yourRank;

  /// No description provided for @restoredFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Your progress was restored from a backup.'**
  String get restoredFromBackup;

  /// No description provided for @nothingToRestore.
  ///
  /// In en, this message translates to:
  /// **'No purchases to restore.'**
  String get nothingToRestore;

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'The game could not start. Please close it and try again.'**
  String get startupFailed;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @problemReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Snakes Slither problem report'**
  String get problemReportTitle;

  /// No description provided for @problemReportId.
  ///
  /// In en, this message translates to:
  /// **'Report ID: {id}'**
  String problemReportId(String id);

  /// No description provided for @problemReportVersion.
  ///
  /// In en, this message translates to:
  /// **'Version: {version}'**
  String problemReportVersion(String version);

  /// No description provided for @problemReportPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform: {platform}'**
  String problemReportPlatform(String platform);

  /// No description provided for @problemReportHighestLevel.
  ///
  /// In en, this message translates to:
  /// **'Highest level: {level}'**
  String problemReportHighestLevel(int level);

  /// No description provided for @cloudSave.
  ///
  /// In en, this message translates to:
  /// **'Google Play Games'**
  String get cloudSave;

  /// No description provided for @cloudSaveLink.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get cloudSaveLink;

  /// No description provided for @cloudSaveOn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get cloudSaveOn;

  /// No description provided for @cloudSaveBusy.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get cloudSaveBusy;

  /// No description provided for @cloudSaveRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cloudSaveRetry;

  /// No description provided for @cloudConflictBadge.
  ///
  /// In en, this message translates to:
  /// **'CLOUD SAVE'**
  String get cloudConflictBadge;

  /// No description provided for @cloudConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Which save do you keep?'**
  String get cloudConflictTitle;

  /// No description provided for @cloudConflictBody.
  ///
  /// In en, this message translates to:
  /// **'This Google Play Games account already has a saved game. The save you don\'t pick will be replaced.'**
  String get cloudConflictBody;

  /// No description provided for @cloudThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get cloudThisDevice;

  /// No description provided for @cloudSaved.
  ///
  /// In en, this message translates to:
  /// **'Cloud save'**
  String get cloudSaved;

  /// No description provided for @cloudSaveSummary.
  ///
  /// In en, this message translates to:
  /// **'Level {level} · {stars} stars · {coins} coins'**
  String cloudSaveSummary(int level, int stars, int coins);

  /// No description provided for @cloudKeepDevice.
  ///
  /// In en, this message translates to:
  /// **'Keep this device'**
  String get cloudKeepDevice;

  /// No description provided for @cloudKeepCloud.
  ///
  /// In en, this message translates to:
  /// **'Keep cloud save'**
  String get cloudKeepCloud;

  /// No description provided for @cloudRestored.
  ///
  /// In en, this message translates to:
  /// **'Your cloud save is loaded.'**
  String get cloudRestored;

  /// No description provided for @reviewBadge.
  ///
  /// In en, this message translates to:
  /// **'YOUR REVIEW'**
  String get reviewBadge;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Enjoying Snakes Slither?'**
  String get reviewTitle;

  /// No description provided for @reviewBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you think. Your review helps us make the game better.'**
  String get reviewBody;

  /// No description provided for @reviewTapStar.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate'**
  String get reviewTapStar;

  /// No description provided for @reviewRating1.
  ///
  /// In en, this message translates to:
  /// **'Not for me'**
  String get reviewRating1;

  /// No description provided for @reviewRating2.
  ///
  /// In en, this message translates to:
  /// **'Could be better'**
  String get reviewRating2;

  /// No description provided for @reviewRating3.
  ///
  /// In en, this message translates to:
  /// **'It\'s okay'**
  String get reviewRating3;

  /// No description provided for @reviewRating4.
  ///
  /// In en, this message translates to:
  /// **'I like it'**
  String get reviewRating4;

  /// No description provided for @reviewRating5.
  ///
  /// In en, this message translates to:
  /// **'I love it!'**
  String get reviewRating5;

  /// No description provided for @reviewCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us more (optional)'**
  String get reviewCommentHint;

  /// No description provided for @reviewSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send review'**
  String get reviewSubmit;

  /// No description provided for @reviewNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get reviewNotNow;

  /// No description provided for @reviewThanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you!'**
  String get reviewThanksTitle;

  /// No description provided for @reviewThanksBody.
  ///
  /// In en, this message translates to:
  /// **'Your review was sent. Pip is wiggling with joy.'**
  String get reviewThanksBody;

  /// No description provided for @reviewStarLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} of 5 stars'**
  String reviewStarLabel(int count);

  /// No description provided for @updateBadge.
  ///
  /// In en, this message translates to:
  /// **'NEW UPDATE'**
  String get updateBadge;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'A new update is here!'**
  String get updateTitle;

  /// No description provided for @updateBody.
  ///
  /// In en, this message translates to:
  /// **'Update Snakes Slither to get the newest levels, fixes and a smoother game.'**
  String get updateBody;

  /// No description provided for @updateForcedBody.
  ///
  /// In en, this message translates to:
  /// **'This version is too old to keep playing. Please update to continue.'**
  String get updateForcedBody;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @dailyReminders.
  ///
  /// In en, this message translates to:
  /// **'Daily reminders'**
  String get dailyReminders;

  /// No description provided for @remindStreakTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your Jungle Streak!'**
  String get remindStreakTitle;

  /// No description provided for @remindStreakBody.
  ///
  /// In en, this message translates to:
  /// **'Play today\'s Daily Puzzle before midnight. Day {day} reward: {coins} coins.'**
  String remindStreakBody(int coins, int day);

  /// No description provided for @remindSaverTitle.
  ///
  /// In en, this message translates to:
  /// **'You can still save your streak'**
  String get remindSaverTitle;

  /// No description provided for @remindSaverBody.
  ///
  /// In en, this message translates to:
  /// **'You missed a day. Open the game today to carry on from Day {day}.'**
  String remindSaverBody(int day);

  /// No description provided for @remindDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Puzzle: {modifier}'**
  String remindDailyTitle(String modifier);

  /// No description provided for @reminderBadge.
  ///
  /// In en, this message translates to:
  /// **'DAILY REMINDER'**
  String get reminderBadge;

  /// No description provided for @reminderAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Want a reminder?'**
  String get reminderAskTitle;

  /// No description provided for @reminderAskBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll help you keep your Jungle Streak, with at most one reminder a day. You can turn it off in Settings.'**
  String get reminderAskBody;

  /// No description provided for @reminderAskYes.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get reminderAskYes;

  /// No description provided for @reminderAskNo.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get reminderAskNo;

  /// No description provided for @remindersBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for this game. Allow them in your phone\'s settings.'**
  String get remindersBlocked;

  /// No description provided for @openPhoneSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openPhoneSettings;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
