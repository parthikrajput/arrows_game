import 'dart:convert';

import 'package:puzzle_core/puzzle_core.dart' show AttemptRules, LogCodes;

import '../logging/app_logger.dart';

/// Economy numbers the team can tune without an app update. The defaults
/// are the launch values; Firebase Remote Config overrides them.
///
/// Values are applied once at startup (before the first frame) from the
/// config fetched on the previous launch, so numbers never change while
/// the player is mid-level or looking at a price.
class RemoteValues {
  RemoteValues._();

  static const defaults = <String, Object>{
    'price_hint_1': 60,
    'price_hint_3': 150,
    'price_shield_1': 80,
    'price_shield_3': 200,
    'price_hammer_1': 100,
    'price_hammer_3': 250,
    'heart_refill_price': 120,
    'heart_refill_max_per_attempt': 2,
    'coins_clear_easy': 15,
    'coins_clear_normal': 20,
    'coins_clear_hard': 30,
    'coins_clear_finale': 50,
    'coins_first_3star': 20,
    'gift_coins_tiers': [150, 180, 210, 250, 300],
    'chest_coins': 1000,
    'rush_seconds': 30,
    'rush_coins_per_snake': 10,
    'rush_full_clear_bonus': 100,
    'rush_snakes_by_tier': [20, 22, 25, 28, 30],
    'daily_clear_coins': 100,
    'shop_ad_coins': 50,
    'shop_ad_daily_max': 5,
    'interstitial_every_wins': 5,
    'interstitial_cooldown_s': 120,
    'interstitial_daily_cap': 20,
    'interstitial_min_level': 11,
    'streak_saver_coins': 200,
    'vip_sku': 'vip_monthly',
    'starter_window_h': 48,
    // Comma-separated level numbers swapped for their pre-validated
    // alternates in phase_1_alt.json.gz ("" = none).
    'levelOverrides': '',
    // Newest build on Google Play, and the oldest build still allowed to
    // play (0 = no update popup / no forced update).
    'latest_version_code': 0,
    'min_version_code': 0,
  };

  static final Map<String, Object> _live = {};

  /// Applies fetched values. Unknown keys and values of the wrong type are
  /// ignored so a bad console edit can't break the economy.
  static void apply(Map<String, Object?> fetched) {
    for (final e in fetched.entries) {
      final d = defaults[e.key];
      if (d == null) continue;
      final v = _coerce(d, e.value);
      if (v == null) {
        AppLogger.instance.warn('config', LogCodes.remoteConfigBadValue, 'bad remote value ignored', {
          'key': e.key,
          'value': '${e.value}',
        });
        continue;
      }
      _live[e.key] = v;
    }
    AttemptRules.refillCost = i('heart_refill_price');
    AttemptRules.maxRefillsPerAttempt = i('heart_refill_max_per_attempt');
  }

  /// Back to launch defaults (tests).
  static void reset() {
    _live.clear();
    AttemptRules.refillCost = defaults['heart_refill_price']! as int;
    AttemptRules.maxRefillsPerAttempt = defaults['heart_refill_max_per_attempt']! as int;
  }

  static Object? _coerce(Object d, Object? v) {
    if (v == null) return null;
    if (d is int) {
      final n = v is num ? v : num.tryParse('$v'.trim());
      return (n == null || n < 0) ? null : n.toInt();
    }
    if (d is List) {
      try {
        final list = v is List ? v : jsonDecode('$v') as List;
        final ints = [for (final x in list) (x as num).toInt()];
        return ints.length == d.length && ints.every((x) => x >= 0) ? ints : null;
      } catch (_) {
        return null;
      }
    }
    return '$v';
  }

  static int i(String key) => (_live[key] ?? defaults[key]) as int;
  static List<int> list(String key) => ((_live[key] ?? defaults[key]) as List).cast<int>();
  static String s(String key) => (_live[key] ?? defaults[key]) as String;

  /// Levels to take from the alternate file.
  static Set<int> get levelOverrides => {
    for (final part in s('levelOverrides').split(','))
      if (int.tryParse(part.trim()) case final n? when n >= 1 && n <= 500) n,
  };
}

/// Where fetched values come from (Firebase in release builds).
abstract class RemoteConfigBackend {
  /// Values activated on the previous launch (cached on device).
  Map<String, Object?> activated();

  /// Fetches and activates for the next launch. Never throws.
  Future<void> fetchForNextLaunch();
}
