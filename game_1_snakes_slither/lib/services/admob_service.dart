import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

import '../logging/app_logger.dart';
import 'ads_service.dart';

/// Ad unit ids. Release builds pass the real ones with --dart-define; the
/// defaults are Google's public test units, which never pay out.
class AdUnits {
  const AdUnits._();
  static String get banner => Platform.isIOS
      ? const String.fromEnvironment('ADMOB_BANNER_IOS', defaultValue: 'ca-app-pub-3940256099942544/2435281174')
      : const String.fromEnvironment('ADMOB_BANNER_ANDROID', defaultValue: 'ca-app-pub-3940256099942544/9214589741');
  static String get interstitial => Platform.isIOS
      ? const String.fromEnvironment('ADMOB_INTERSTITIAL_IOS', defaultValue: 'ca-app-pub-3940256099942544/4411468910')
      : const String.fromEnvironment(
          'ADMOB_INTERSTITIAL_ANDROID',
          defaultValue: 'ca-app-pub-3940256099942544/1033173712',
        );
  static String get rewarded => Platform.isIOS
      ? const String.fromEnvironment('ADMOB_REWARDED_IOS', defaultValue: 'ca-app-pub-3940256099942544/1712485313')
      : const String.fromEnvironment('ADMOB_REWARDED_ANDROID', defaultValue: 'ca-app-pub-3940256099942544/5224354917');
}

/// Google AdMob behind [AdsService], with UMP consent first. No ad of any kind
/// is requested until [start] has set the age rules and UMP allows requests.
class AdMobService extends AdsService {
  AdMobService({this.consentDebug});

  /// Test builds pretend to be in Europe with this; the game leaves it out.
  final ConsentDebugSettings? consentDebug;

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  bool _started = false;
  bool _childDirected = true;

  /// Ads may be requested. Banners already on screen wait for this.
  final _allowed = ValueNotifier<bool>(false);

  final _consentRetry = AdRetry();
  final _interstitialRetry = AdRetry();
  final _rewardedRetry = AdRetry();

  /// Children always get non-personalised ads. For everyone else the SDK reads
  /// the player's own UMP choice.
  AdRequest get _request => AdRequest(nonPersonalizedAds: _childDirected);

  @override
  bool get rewardedReady => _rewarded != null;

  @override
  bool get interstitialReady => _interstitial != null;

  @override
  Future<void> start({required bool childDirected}) async {
    if (_started) return;
    _started = true;
    _childDirected = childDirected;
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        ageRestrictedTreatment: childDirected ? AgeRestrictedTreatment.child : AgeRestrictedTreatment.unspecified,
        maxAdContentRating: childDirected ? MaxAdContentRating.g : MaxAdContentRating.pg,
      ),
    );
    // Lives as long as the app does.
    AppLifecycleListener(
      onResume: () {
        _consentRetry.resume();
        _interstitialRetry.resume();
        _rewardedRetry.resume();
      },
    );
    await _checkConsent();
  }

  /// Tries again later when it could not reach Google, for example offline.
  Future<void> _checkConsent() async {
    if (await _gatherConsent(underAge: _childDirected)) {
      _consentRetry.reset();
    } else {
      _consentRetry.schedule(_checkConsent);
    }
    await _applyConsent();
  }

  /// UMP consent (EEA / UK). Shows the form only where it is required, and
  /// waits for the player's answer however long that takes. False when the
  /// check itself failed.
  Future<bool> _gatherConsent({required bool underAge}) {
    final done = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: underAge, consentDebugSettings: consentDebug),
      () => ConsentForm.loadAndShowConsentFormIfRequired((e) {
        if (!done.isCompleted) done.complete(e == null);
      }),
      (e) {
        AppLogger.instance.warn('ads', LogCodes.adsLoadFailure, 'consent update failed', {'error': e.message});
        if (!done.isCompleted) done.complete(false);
      },
    );
    return done.future;
  }

  /// Starts loading once UMP allows it, and stops when it no longer does.
  Future<void> _applyConsent() async {
    final can = await ConsentInformation.instance.canRequestAds();
    if (can == _allowed.value) return;
    if (!can) {
      _allowed.value = false;
      _interstitialRetry.cancel();
      _rewardedRetry.cancel();
      _interstitial?.dispose();
      _interstitial = null;
      _rewarded?.dispose();
      _setRewarded(null);
      return;
    }
    await MobileAds.instance.initialize();
    _allowed.value = true;
    if (_interstitial == null) _loadInterstitial();
    if (_rewarded == null) _loadRewarded();
  }

  /// Settings › Privacy choices.
  @override
  Future<void> showPrivacyOptions() => ConsentForm.showPrivacyOptionsForm((_) {
    if (_started) _applyConsent();
  });

  void _loadInterstitial() {
    if (!_allowed.value) return;
    InterstitialAd.load(
      adUnitId: AdUnits.interstitial,
      request: _request,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialRetry.reset();
          _interstitial = ad;
        },
        onAdFailedToLoad: (e) {
          AppLogger.instance.warn('ads', LogCodes.adsLoadFailure, 'interstitial', {'error': e.message});
          _interstitialRetry.schedule(_loadInterstitial);
        },
      ),
    );
  }

  void _setRewarded(RewardedAd? ad) {
    _rewarded = ad;
    onRewardedChanged?.call();
  }

  void _loadRewarded() {
    if (!_allowed.value) return;
    RewardedAd.load(
      adUnitId: AdUnits.rewarded,
      request: _request,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedRetry.reset();
          _setRewarded(ad);
        },
        onAdFailedToLoad: (e) {
          AppLogger.instance.warn('ads', LogCodes.adsLoadFailure, 'rewarded', {'error': e.message});
          _rewardedRetry.schedule(_loadRewarded);
        },
      ),
    );
  }

  @override
  Future<bool> showRewarded(String placement) async {
    final ad = _rewarded;
    if (ad == null) return false;
    _setRewarded(null);
    final done = Completer<bool>();
    var earned = false;
    ad.onPaidEvent = (_, valueMicros, _, currency) => onPaid?.call('rewarded', placement, valueMicros / 1e6, currency);
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadRewarded();
        AppLogger.instance.warn('ads', LogCodes.adsShowFailure, placement, {'error': e.message});
        onFail?.call(placement, e.message);
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return done.future;
  }

  @override
  Future<bool> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) return false;
    _interstitial = null;
    final done = Completer<bool>();
    ad.onPaidEvent = (_, valueMicros, _, currency) =>
        onPaid?.call('interstitial', 'level_complete', valueMicros / 1e6, currency);
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
        if (!done.isCompleted) done.complete(true);
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadInterstitial();
        onFail?.call('level_complete', e.message);
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show();
    return done.future;
  }

  @override
  Widget banner() => _AdaptiveBanner(allowed: _allowed, request: () => _request, onPaid: onPaid);
}

/// Anchored adaptive banner. The parent reserves [bannerReserveFor] up front,
/// so nothing moves when the ad arrives.
class _AdaptiveBanner extends StatefulWidget {
  const _AdaptiveBanner({required this.allowed, required this.request, this.onPaid});

  /// Nothing is requested before this turns true.
  final ValueListenable<bool> allowed;
  final AdRequest Function() request;
  final void Function(String format, String placement, double value, String currency)? onPaid;
  @override
  State<_AdaptiveBanner> createState() => _AdaptiveBannerState();
}

class _AdaptiveBannerState extends State<_AdaptiveBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _loading = false;
  final _retry = AdRetry();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _retry.resume);
    widget.allowed.addListener(_onAllowed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  void _onAllowed() {
    if (widget.allowed.value) {
      _load();
      return;
    }
    // Consent was withdrawn: take the ad off the screen too.
    final ad = _ad;
    setState(() {
      _ad = null;
      _loaded = false;
    });
    ad?.dispose();
  }

  Future<void> _load() async {
    if (_ad != null || _loading || !widget.allowed.value) return;
    _loading = true;
    final screen = MediaQuery.sizeOf(context).width;
    final size = await _sizeFor(math.min(screen, bannerMaxWidth).truncate(), bannerReserveFor(screen));
    _loading = false;
    if (!mounted || !widget.allowed.value) return;
    _ad = BannerAd(
      adUnitId: AdUnits.banner,
      size: size,
      request: widget.request(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _retry.reset();
          if (mounted && identical(ad, _ad)) setState(() => _loaded = true);
        },
        onPaidEvent: (_, valueMicros, _, currency) =>
            widget.onPaid?.call('banner', 'banner', valueMicros / 1e6, currency),
        onAdFailedToLoad: (ad, e) {
          AppLogger.instance.warn('ads', LogCodes.adsLoadFailure, 'banner', {'error': e.message});
          // A failed refresh keeps the ad that is already showing.
          if (_loaded || !identical(ad, _ad)) return;
          _ad = null;
          ad.dispose();
          _retry.schedule(() {
            if (mounted) _load();
          });
        },
      ),
    )..load();
  }

  /// The adaptive size when it fits the reserved strip, else the classic
  /// 320x50. The newer "large" adaptive size can be 150 dp high, which would
  /// be cut off or squeeze the board.
  Future<AdSize> _sizeFor(int width, double reserved) async {
    // ignore: deprecated_member_use
    final size = await AdSize.getAnchoredAdaptiveBannerAdSize(Orientation.portrait, width);
    return size != null && size.height <= reserved ? size : AdSize.banner;
  }

  @override
  void dispose() {
    widget.allowed.removeListener(_onAllowed);
    _lifecycle.dispose();
    _retry.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return Center(
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
