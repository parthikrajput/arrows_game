import 'dart:math';

import '../data/save_store.dart';
import '../data/save_values.dart';

abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  @override
  DateTime now() => DateTime.now();
}

/// Day keys and the time-travel lock for daily rewards (wheel, Daily, streak).
/// Server time is added with the backend later; for now the trusted time is
/// the latest device time ever seen.
class TimeGuard {
  TimeGuard(this._store, this.clock, {this.onTimeTravel}) {
    final j = _store.read(_key) ?? const {};
    _lastTrustedUtc = j.dateAt('lastTrustedUtc')?.toUtc();
    final skewMs = j.intAt('serverSkewMs');
    _serverSkew = skewMs == null ? null : Duration(milliseconds: skewMs);
    installId = j.stringAt('installId') ?? _newInstallId();
    observe();
  }

  static const _key = 'time';

  /// Told once per launch when the clock was moved back past [tolerance].
  final void Function(Duration back)? onTimeTravel;
  bool _reported = false;

  /// Clocks may drift; only a jump back of more than this locks rewards.
  static const tolerance = Duration(hours: 2);

  final SaveStore _store;
  final Clock clock;
  DateTime? _lastTrustedUtc;
  Duration? _serverSkew;

  /// Random, per install. Seeds the wheel so results can't be shared.
  late final String installId;

  /// The time every daily feature goes by: the device clock, corrected by
  /// the server offset once one is known.
  DateTime now() {
    final n = clock.now();
    return _serverSkew == null ? n : n.subtract(_serverSkew!);
  }

  /// Local date YYYY-MM-DD; rolls over at local midnight.
  String dayKey() => keyOf(now());

  /// Day key of the local day before today.
  String yesterdayKey() {
    final n = now();
    return keyOf(DateTime(n.year, n.month, n.day - 1));
  }

  static String keyOf(DateTime n) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)}';
  }

  /// Whole calendar days from day key [from] to [to]. Counted on UTC dates,
  /// so a daylight-saving change never makes a day 23 or 25 hours long.
  /// Null when either key can't be read.
  static int? daysBetween(String from, String to) {
    DateTime? utc(String k) {
      final d = DateTime.tryParse(k);
      return d == null ? null : DateTime.utc(d.year, d.month, d.day);
    }

    final a = utc(from), b = utc(to);
    if (a == null || b == null) return null;
    return b.difference(a).inDays;
  }

  bool get isTimeTravel {
    final t = _lastTrustedUtc;
    if (t != null && clock.now().toUtc().isBefore(t.subtract(tolerance))) return true;
    final skew = _serverSkew;
    if (skew != null && skew.abs() > tolerance) return true;
    return false;
  }

  /// Records the device-to-server clock offset (`deviceUtc - serverUtc`) so
  /// forward clock manipulation is detected and [dayKey] stays anchored.
  void syncServerTime(DateTime serverUtc) {
    final nowUtc = clock.now().toUtc();
    _serverSkew = nowUtc.difference(serverUtc.toUtc());
    if (_lastTrustedUtc == null || serverUtc.toUtc().isAfter(_lastTrustedUtc!)) {
      _lastTrustedUtc = serverUtc.toUtc();
    }
    observe();
  }

  /// Call on app start and before each reward claim.
  void observe() {
    final now = clock.now().toUtc();
    final t = _lastTrustedUtc;
    if (!_reported && t != null && now.isBefore(t.subtract(tolerance))) {
      _reported = true;
      onTimeTravel?.call(t.difference(now));
    }
    if (!_reported && _serverSkew != null && _serverSkew!.abs() > tolerance) {
      _reported = true;
      onTimeTravel?.call(_serverSkew!.abs());
    }
    if (_lastTrustedUtc == null || now.isAfter(_lastTrustedUtc!)) _lastTrustedUtc = now;
    _store.write(_key, {
      'lastTrustedUtc': _lastTrustedUtc!.toIso8601String(),
      if (_serverSkew != null) 'serverSkewMs': _serverSkew!.inMilliseconds,
      'installId': installId,
    });
  }

  static String _newInstallId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}
