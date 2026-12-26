import 'package:puzzle_core/puzzle_core.dart';

import '../../services/analytics.dart';

/// Gameplay analytics for one board: a numbered level or today's Daily.
///
/// Sends only start / end-of-attempt summaries (never per tap or move).
/// Owns the attempt number (persisted, so it survives app restarts) and the
/// play clock (stopped while paused or on the Second Chance popup).
class PlayTracker {
  PlayTracker.level(this._analytics, this.level) : daily = null;

  PlayTracker.daily(this._analytics, this.level, {required String dayKey, required String modifier})
    : daily = {'day_key': dayKey, 'modifier': modifier};

  final Analytics _analytics;
  final Level level;

  /// Daily context (day_key, modifier); null on a numbered level.
  final Map<String, Object>? daily;

  bool get isDaily => daily != null;
  String get _key => isDaily ? 'daily' : '${level.number}';

  final _clock = Stopwatch();
  int _attempt = 0;
  bool _open = false;

  int get attempt => _attempt;
  int get seconds => _clock.elapsed.inSeconds;

  /// Context on every gameplay event.
  Map<String, Object> _ctx([Map<String, Object> extra = const {}]) => {
    if (isDaily) ...daily! else 'level': level.number,
    'mode': isDaily ? 'daily' : 'level',
    'attempt': _attempt,
    ...extra,
  };

  void _log(String name, Map<String, Object> params) => _analytics.log(name, _ctx(params));

  // ---- attempt lifecycle ---------------------------------------------------

  void start({bool retry = false}) {
    _attempt = _analytics.nextAttempt(_key);
    _open = true;
    _clock
      ..reset()
      ..start();
    _log(isDaily ? 'daily_start' : 'level_start', {
      'retry': retry,
      'snakes': level.board.snakes.length,
      'grid': '${level.board.width}x${level.board.height}',
    });
  }

  void pause() => _clock.stop();
  void resume() {
    if (_open) _clock.start();
  }

  void win(Attempt a, {required bool firstClear}) {
    if (!_open) return;
    _open = false;
    _clock.stop();
    _log(isDaily ? 'daily_clear' : 'level_win', {
      ..._summary(a),
      'stars': '${a.stars}',
      'par_moves': level.parMoves,
      'moves_over_par': (a.moves - level.parMoves).clamp(0, 999),
      'first_clear': firstClear,
    });
    _analytics.resetAttempts(_key);
  }

  /// [reason]: declined (No thanks / countdown), no_options (nothing left to
  /// revive with).
  void fail(Attempt a, {required String reason}) {
    if (!_open) return;
    _open = false;
    _clock.stop();
    _log(isDaily ? 'daily_fail' : 'level_fail', {..._summary(a), 'reason': reason});
  }

  /// The player left an unfinished attempt. [reason]: exit, restart.
  void quit(Attempt a, {required String reason, required bool onSecondChance}) {
    if (!_open) return;
    _open = false;
    _clock.stop();
    _log(isDaily ? 'daily_quit' : 'level_quit', {
      ..._summary(a),
      'reason': reason,
      'hearts_left': a.hearts,
      'on_second_chance': onSecondChance,
    });
  }

  Map<String, Object> _summary(Attempt a) => {
    'moves': a.moves,
    'duration_s': seconds,
    'hearts_lost': a.heartsLost,
    'hints': a.boosterUses[Booster.hint] ?? 0,
    'shields': a.boosterUses[Booster.shield] ?? 0,
    'hammers': a.boosterUses[Booster.hammer] ?? 0,
    'revives': a.adRevives + a.refills,
  };

  // ---- moments inside an attempt ------------------------------------------

  void outOfHearts(Attempt a, {required bool adOffered, required bool refillOffered}) {
    pause();
    _log('out_of_hearts', {
      'moves': a.moves,
      'duration_s': seconds,
      'ad_offered': adOffered,
      'refill_offered': refillOffered,
      'revives': a.adRevives + a.refills,
    });
  }

  void revive(String type) {
    _log('revive', {'type': type});
    resume();
  }

  void booster(Booster b, Attempt a) => _log('booster_use', {'booster': b.name, 'moves': a.moves});

  /// The booster was out; what the player picked in the mini shop:
  /// single, pack, dismiss.
  void boosterOut(Booster b, String choice, {required bool canAfford}) =>
      _log('booster_out', {'booster': b.name, 'choice': choice, 'can_afford': canAfford});

  /// The board can't be won any more (Stuck sheet).
  void softlock(Attempt a) => _log('softlock', {'moves': a.moves});

  void hintFail() => _log('hint_fail', const {});

  void gift({required bool chest, required int coins}) =>
      _log(chest ? 'chest_open' : 'gift_open', {'coins': coins});

  /// Frame stats for the board just finished (one event per level end).
  /// Device tier comes from the `device_tier` user property.
  void perf({required int frames, required double jankRatio, required int p95RasterUs}) {
    if (frames == 0) return;
    _log('level_perf', {
      'frames': frames,
      'jank_pct': (jankRatio * 100).round(),
      'p95_raster_ms': (p95RasterUs / 1000).round(),
    });
  }
}
