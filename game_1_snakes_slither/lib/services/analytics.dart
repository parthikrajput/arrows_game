import '../data/save_store.dart';
import '../logging/app_logger.dart';

/// Where analytics events go besides the local log (Firebase Analytics in
/// release builds once the Firebase project is configured).
abstract class AnalyticsBackend {
  void logEvent(String name, Map<String, Object> params);
  void setUserProperty(String name, String? value);
  void setChildDirected(bool on);
}

/// Product analytics: the only door to Firebase Analytics.
///
/// - Only agreed event names are accepted, so a typo can't create a new
///   event in the dashboard.
/// - A `level` number on any event becomes the shared level context
///   (`level_id`, `tier`, `slot` as text), so GA4 dimensions work.
/// - Events wait until the player has passed the age gate (consent), then
///   go out in order; with "Share diagnostics" off they are dropped.
/// - Only end-of-level aggregates are sent; never one event per tap or move.
class Analytics {
  Analytics({AnalyticsBackend? backend, this.store}) {
    _backend = backend;
  }

  AnalyticsBackend? _backend;
  AnalyticsBackend? get backend => _backend;

  /// Firebase starts after the first frame, often after consent is already
  /// known; whatever was held meanwhile is sent once it is here.
  set backend(AnalyticsBackend? b) {
    _backend = b;
    if (b == null) return;
    final child = _childDirected;
    if (child != null) b.setChildDirected(child);
    if (_enabled == true) _flush();
  }

  bool? _childDirected;

  /// Keeps attempt counts across app restarts (tests may leave it out).
  final SaveStore? store;

  /// Core events every game sends (standard §15).
  static const core = {
    'level_start',
    'level_win',
    'level_fail',
    'booster_use',
    'revive',
    'ad_show',
    'iap_purchase',
    'daily_clear',
    'streak_update',
    'ftue_step',
  };

  /// Snakes Slither events.
  static const custom = {
    'coins_earn',
    'coins_spend',
    'gift_open',
    'chest_open',
    'rush_end',
    'spin_result',
    'streak_saver',
    'time_lock',
    'hint_fail',
    'softlock',
    'ad_fail',
    'level_quit',
    'out_of_hearts',
    'daily_start',
    'daily_fail',
    'daily_quit',
    'ad_offer',
    'booster_out',
    'not_enough_coins',
    'iap_start',
    'iap_fail',
    'consent_result',
    'app_error',
    'level_perf',
    'ad_revenue',
    'review_prompt',
    'review_dismiss',
    'review_submit',
    'update_prompt',
    'update_click',
    'reminder_set',
    'reminder_open',
    // Firebase standard event (GA4 revenue reports read it).
    'purchase',
  };

  static const userProperties = {'level_band', 'payer', 'vip', 'device_tier', 'audience'};

  /// Firebase limits.
  static const maxNameLength = 40;
  static const maxParams = 25;
  static const maxTextLength = 100;

  /// Last events, newest last, for tests and "Report a problem".
  final recent = <(String, Map<String, Object>)>[];

  bool? _enabled;
  final _held = <(String, Map<String, Object>)>[];
  final _heldProps = <String, String?>{};

  /// True once the player passed the age gate and diagnostics are on.
  bool get sending => _enabled == true;

  /// Called after the age gate and whenever "Share diagnostics" changes.
  /// Held events are sent (on) or dropped (off).
  void setCollection({required bool enabled}) {
    _enabled = enabled;
    if (!enabled) {
      _held.clear();
      _heldProps.clear();
      return;
    }
    _flush();
  }

  /// Sends what was held, in order. Without a backend it keeps holding.
  void _flush() {
    final b = _backend;
    if (b == null) return;
    for (final e in _heldProps.entries) {
      b.setUserProperty(e.key, e.value);
    }
    _heldProps.clear();
    for (final (name, params) in _held) {
      b.logEvent(name, params);
    }
    _held.clear();
  }

  void log(String name, [Map<String, Object> params = const {}]) {
    if (!core.contains(name) && !custom.contains(name)) {
      assert(false, 'Unknown analytics event "$name"');
      return;
    }
    final p = withContext(params);
    assert(name.length <= maxNameLength && p.length <= maxParams, 'event "$name" breaks Firebase limits');
    recent.add((name, p));
    if (recent.length > 200) recent.removeAt(0);
    AppLogger.instance.debug('analytics', 'A-EVENT', name, p);
    switch (_enabled) {
      case true when _backend != null:
        _backend!.logEvent(name, p);
      case true || null:
        if (_held.length < 200) _held.add((name, p));
      case false:
        break;
    }
  }

  void setUserProperty(String name, String? value) {
    assert(userProperties.contains(name), 'Unknown user property "$name"');
    switch (_enabled) {
      case true when _backend != null:
        _backend!.setUserProperty(name, value);
      case true || null:
        _heldProps[name] = value;
      case false:
        break;
    }
  }

  /// Under-13 players: no ad personalisation in analytics.
  void setChildDirected(bool on) {
    _childDirected = on;
    _backend?.setChildDirected(on);
  }

  // ---- level context -------------------------------------------------------

  /// Replaces a numeric `level` with text context, trims text to Firebase's
  /// limit and keeps only numbers and text.
  static Map<String, Object> withContext(Map<String, Object> params) {
    final out = <String, Object>{};
    for (final e in params.entries) {
      if (e.key == 'level' && e.value is int) {
        final n = e.value as int;
        out['level_id'] = '$n';
        out['tier'] = tierOf(n);
        out['slot'] = slotOf(n);
        continue;
      }
      final v = e.value;
      if (v is num) {
        out[e.key] = v;
      } else if (v is bool) {
        out[e.key] = v ? 'yes' : 'no';
      } else {
        final s = '$v';
        out[e.key] = s.length > maxTextLength ? s.substring(0, maxTextLength) : s;
      }
    }
    return out;
  }

  /// Difficulty tier (02 §2): ftue, t1 … t5.
  static String tierOf(int level) => switch (level) {
    <= 10 => 'ftue',
    <= 100 => 't1',
    <= 200 => 't2',
    <= 300 => 't3',
    <= 400 => 't4',
    _ => 't5',
  };

  /// Block role (02 §3/§4): intro, practice, breather, ramp, hard,
  /// milestone, finale.
  static String slotOf(int level) {
    if (level == 500) return 'finale';
    final x = level % 10;
    if (level <= 10) {
      return switch (x) {
        1 => 'intro',
        2 || 3 || 4 => 'practice',
        5 => 'breather',
        0 => 'milestone',
        _ => 'ramp',
      };
    }
    return switch (x) {
      1 => 'intro',
      2 || 3 || 4 => 'practice',
      5 => 'breather',
      9 => 'hard',
      0 => 'milestone',
      _ => 'ramp',
    };
  }

  /// Bucket for the `level_band` user property.
  static String levelBand(int highestCleared) => switch (highestCleared) {
    0 => '0',
    <= 10 => '1-10',
    <= 25 => '11-25',
    <= 50 => '26-50',
    <= 100 => '51-100',
    <= 200 => '101-200',
    <= 300 => '201-300',
    <= 400 => '301-400',
    < 500 => '401-499',
    _ => '500',
  };

  // ---- attempts (persisted, so a restart of the app keeps the count) -------

  static const _key = 'analytics';
  final _memAttempts = <String, int>{};

  Map<String, int> _attempts() {
    final s = store;
    if (s == null) return _memAttempts;
    final raw = s.read(_key)?['attempts'];
    return {
      if (raw is Map)
        for (final e in raw.entries)
          if (e.value case final int n) '${e.key}': n,
    };
  }

  void _saveAttempts(Map<String, int> a) {
    final s = store;
    if (s == null) {
      _memAttempts
        ..clear()
        ..addAll(a);
      return;
    }
    s.write(_key, {...?s.read(_key), 'attempts': a});
  }

  /// Starts a new attempt at [key] (a level number, or "daily") and returns
  /// its 1-based number since the last win there.
  int nextAttempt(String key) {
    final a = _attempts();
    final n = (a[key] ?? 0) + 1;
    a[key] = n;
    _saveAttempts(a);
    return n;
  }

  /// Current attempt number at [key] (0 = never started).
  int attempt(String key) => _attempts()[key] ?? 0;

  /// After a win the next try counts from 1 again.
  void resetAttempts(String key) {
    final a = _attempts()..remove(key);
    _saveAttempts(a);
  }
}

/// How cubits report events without knowing about Firebase.
typedef Track = void Function(String name, Map<String, Object> params);

/// Counts errors for GA4 (`app_error{code, category}`), at most once per
/// code per session so a loop can't flood the dashboard. Details stay in
/// Crashlytics.
class AnalyticsErrorSink implements LogSink {
  AnalyticsErrorSink(this.analytics);
  final Analytics analytics;
  final _seen = <String>{};

  @override
  void write(LogEntry e) {
    if (e.level.index < LogLevel.error.index || e.category == 'analytics') return;
    if (!_seen.add(e.code)) return;
    analytics.log('app_error', {'code': e.code, 'category': e.category, 'fatal': e.level == LogLevel.fatal});
  }

  @override
  Future<void> flush() async {}
}
