import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/save_store.dart';
import '../data/save_values.dart';
import '../services/ads_service.dart';
import '../services/analytics.dart';
import '../services/remote_config.dart';
import '../services/time_guard.dart';

class AdsState extends Equatable {
  const AdsState({
    this.winsSinceInterstitial = 0,
    this.lastFullscreenUtc,
    this.interstitialsToday = 0,
    this.dayKey = '',
    this.vipActiveUntil,
    this.rewardedReady = false,
  });

  final int winsSinceInterstitial;
  final DateTime? lastFullscreenUtc;
  final int interstitialsToday;
  final String dayKey;

  /// Set from a validated subscription receipt (IAP milestone).
  final DateTime? vipActiveUntil;

  /// A rewarded ad is loaded. Never saved; here so screens rebuild.
  final bool rewardedReady;

  /// A renewal can't be seen offline, so ads stay off this long after the
  /// paid time. Once the store answers "not renewed" the grace ends early.
  static const vipOfflineGrace = Duration(hours: 72);

  /// Inside the paid time itself, without the grace.
  bool vipPaidAt(DateTime now) => vipActiveUntil != null && now.isBefore(vipActiveUntil!);

  bool vipActiveAt(DateTime now) => vipActiveUntil != null && now.isBefore(vipActiveUntil!.add(vipOfflineGrace));

  Map<String, dynamic> toJson() => {
    'wins': winsSinceInterstitial,
    'lastFullscreenUtc': lastFullscreenUtc?.toIso8601String(),
    'today': interstitialsToday,
    'dayKey': dayKey,
    'vipActiveUntil': vipActiveUntil?.toIso8601String(),
  };

  factory AdsState.fromJson(Map<String, dynamic> j) => AdsState(
    winsSinceInterstitial: j.intAt('wins') ?? 0,
    lastFullscreenUtc: j.dateAt('lastFullscreenUtc'),
    interstitialsToday: j.intAt('today') ?? 0,
    dayKey: j.stringAt('dayKey') ?? '',
    vipActiveUntil: j.dateAt('vipActiveUntil'),
  );

  AdsState copyWith({
    int? wins,
    DateTime? lastFullscreenUtc,
    int? today,
    String? dayKey,
    DateTime? Function()? vipActiveUntil,
    bool? rewardedReady,
  }) => AdsState(
    winsSinceInterstitial: wins ?? winsSinceInterstitial,
    lastFullscreenUtc: lastFullscreenUtc ?? this.lastFullscreenUtc,
    interstitialsToday: today ?? interstitialsToday,
    dayKey: dayKey ?? this.dayKey,
    vipActiveUntil: vipActiveUntil != null ? vipActiveUntil() : this.vipActiveUntil,
    rewardedReady: rewardedReady ?? this.rewardedReady,
  );

  @override
  List<Object?> get props => [
    winsSinceInterstitial,
    lastFullscreenUtc,
    interstitialsToday,
    dayKey,
    vipActiveUntil,
    rewardedReady,
  ];
}

/// Where a win happened, so interstitials respect the "never surprise" rules.
class WinContext {
  const WinContext({
    required this.level,
    this.isDaily = false,
    this.isRush = false,
    this.hasGiftBasket = false,
    this.hasRush = false,
    this.hasChest = false,
  });
  final int level;
  final bool isDaily;
  final bool isRush;
  final bool hasGiftBasket;
  final bool hasRush;
  final bool hasChest;
  bool get countsTowardCadence => level > AdsCubit.noAdsUpToLevel && !isDaily && !isRush;
}

/// Interstitial cadence, cooldown, daily cap and VIP. Rewarded ads also go
/// through here so the cooldown sees every full-screen ad.
class AdsCubit extends Cubit<AdsState> {
  /// Height reserved for the anchored adaptive banner (dp).
  static const bannerReserve = 60.0;

  /// Banners show from Level 11 on (none during the first ten levels).
  static int get bannerFromLevel => RemoteValues.i('interstitial_min_level');

  AdsCubit(this._store, this._ads, this._time) : super(_load(_store).copyWith(rewardedReady: _ads.rewardedReady)) {
    _ads.onRewardedChanged = () {
      if (!isClosed) emit(state.copyWith(rewardedReady: _ads.rewardedReady));
    };
    _ads.onFail = (placement, error) =>
        onTrack?.call('ad_fail', {'format': placement == 'level_complete' ? 'interstitial' : 'rewarded', 'placement': placement, 'code': error});
    // Per-placement revenue. Total ad revenue in GA4 comes from AdMob's own
    // ad_impression once AdMob is linked to Firebase, so this name differs.
    _ads.onPaid = (format, placement, value, currency) => onTrack?.call('ad_revenue', {
      'format': format,
      'placement': placement,
      'ad_value': value,
      'ad_currency': currency,
    });
  }

  /// Analytics hook (ad_offer / ad_show / ad_fail / ad_revenue).
  Track? onTrack;

  /// A rewarded-ad button was put in front of the player (opt-in base).
  void offered(String placement) => onTrack?.call('ad_offer', {'placement': placement, 'ready': _ads.rewardedReady});

  static const _key = 'ads';
  static int get noAdsUpToLevel => RemoteValues.i('interstitial_min_level') - 1;
  static int get winsPerInterstitial => RemoteValues.i('interstitial_every_wins');
  static Duration get cooldown => Duration(seconds: RemoteValues.i('interstitial_cooldown_s'));
  static int get dailyCap => RemoteValues.i('interstitial_daily_cap');

  final SaveStore _store;
  final AdsService _ads;
  final TimeGuard _time;

  static AdsState _load(SaveStore s) {
    final j = s.read(_key);
    return j == null ? const AdsState() : AdsState.fromJson(j);
  }

  @override
  void onChange(Change<AdsState> change) {
    super.onChange(change);
    _store.write(_key, change.nextState.toJson());
  }

  DateTime get _now => _time.clock.now().toUtc();
  bool get vipActive => state.vipActiveAt(_now);
  bool get vipPaid => state.vipPaidAt(_now);

  AdsState _rolled() {
    final key = _time.dayKey();
    return state.dayKey == key ? state : state.copyWith(dayKey: key, today: 0);
  }

  /// Count a numbered win. A deferred win stays in the counter.
  void recordWin(WinContext w) {
    if (!w.countsTowardCadence) return;
    emit(state.copyWith(wins: state.winsSinceInterstitial + 1));
  }

  bool shouldShowInterstitial(WinContext w) {
    final s = _rolled();
    if (vipActive) return false;
    if (!w.countsTowardCadence) return false;
    if (w.hasGiftBasket || w.hasRush || w.hasChest) return false;
    if (s.winsSinceInterstitial < winsPerInterstitial) return false;
    final last = s.lastFullscreenUtc;
    if (last != null && _now.difference(last) < cooldown) return false;
    if (s.interstitialsToday >= dailyCap) return false;
    return _ads.interstitialReady;
  }

  /// Runs after "Next" on Level Complete, before the next level loads.
  Future<void> maybeShowInterstitial(WinContext w) async {
    if (!shouldShowInterstitial(w)) return;
    final shown = await _ads.showInterstitial();
    if (!shown) return;
    onTrack?.call('ad_show', {'format': 'interstitial', 'placement': 'level_complete', 'level': w.level});
    final s = _rolled();
    emit(s.copyWith(wins: 0, today: s.interstitialsToday + 1, lastFullscreenUtc: _now));
  }

  /// Every rewarded ad goes through here. True only when the reward was earned.
  Future<bool> showRewarded(String placement) async {
    if (!_ads.rewardedReady) {
      onTrack?.call('ad_fail', {'format': 'rewarded', 'placement': placement, 'code': 'not_ready'});
      return false;
    }
    final earned = await _ads.showRewarded(placement);
    onTrack?.call('ad_show', {'format': 'rewarded', 'placement': placement, 'earned': earned});
    emit(state.copyWith(lastFullscreenUtc: _now));
    return earned;
  }

  bool get rewardedReady => _ads.rewardedReady;

  AdsService get service => _ads;

  /// Banner on Home / Map / gameplay: from L11, never for VIP.
  bool bannerFor(int level) => level >= bannerFromLevel && !vipActive;

  /// Called by the IAP layer with a validated expiry (null = not subscribed).
  void setVipUntil(DateTime? until) => emit(state.copyWith(vipActiveUntil: () => until));
}
