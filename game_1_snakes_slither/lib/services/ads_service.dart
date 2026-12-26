import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Widest banner asked for; wider screens centre it.
const bannerMaxWidth = 600.0;

/// Height kept free for a banner on a screen this wide: the shape of a 320x50
/// ad, at most 90 dp. Known before the ad loads, so the layout never jumps.
double bannerReserveFor(double screenWidth) =>
    (math.min(screenWidth, bannerMaxWidth) * 50 / 320).ceilToDouble().clamp(50.0, 90.0);

/// Waits between failed ad loads: 30, 60, then 120 seconds, then it stops until
/// [resume]. A successful load starts the count again.
class AdRetry {
  static const maxRetries = 3;
  static const firstWait = Duration(seconds: 30);
  int _failures = 0;
  Timer? _timer;

  /// The load that failed and has not been tried again yet.
  void Function()? _waiting;

  void schedule(void Function() load) {
    _timer?.cancel();
    _waiting = load;
    if (_failures >= maxRetries) return;
    _timer = Timer(firstWait * (1 << _failures++), _run);
  }

  /// The player came back to the game, maybe with internet again: tries a
  /// failed load now, with a fresh count. Does nothing when none is waiting.
  void resume() {
    if (_waiting == null) return;
    _failures = 0;
    _run();
  }

  void _run() {
    final load = _waiting;
    cancel();
    load?.call();
  }

  void reset() => _failures = 0;
  void cancel() {
    _timer?.cancel();
    _waiting = null;
  }
}

/// Ad network. AdMobService on phones; the fake (always succeeds) in tests and
/// on platforms without ads. Callers go through AdsCubit, which applies the rules.
abstract class AdsService {
  /// A full-screen ad failed to show (`ad_fail`).
  void Function(String placement, String error)? onFail;

  /// Ad revenue for one impression (AdMob paid event): format, placement,
  /// value in currency units, ISO currency.
  void Function(String format, String placement, double value, String currency)? onPaid;

  /// Loads consent and the ad SDK. Children get child-directed, G-rated,
  /// non-personalised ads.
  Future<void> start({required bool childDirected}) async {}

  /// Settings › Privacy choices (UMP privacy options form).
  Future<void> showPrivacyOptions() async {}

  /// Anchored adaptive banner; empty where ads don't exist.
  Widget banner() => const SizedBox.shrink();

  bool get rewardedReady;

  /// [rewardedReady] changed: an ad finished loading or was used up.
  void Function()? onRewardedChanged;
  bool get interstitialReady;

  /// True only when the reward callback fired (closing early = false).
  Future<bool> showRewarded(String placement);

  /// True when the ad was actually shown.
  Future<bool> showInterstitial();
}

class FakeAdsService extends AdsService {
  @override
  bool get rewardedReady => true;

  @override
  bool get interstitialReady => true;

  @override
  Future<bool> showRewarded(String placement) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return true;
  }

  @override
  Future<bool> showInterstitial() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return true;
  }
}
