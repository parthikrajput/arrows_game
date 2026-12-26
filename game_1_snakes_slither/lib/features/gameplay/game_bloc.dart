import 'dart:isolate';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:puzzle_core/full_rules.dart' show St;
import 'package:puzzle_core/puzzle_core.dart';

import '../../contracts/view_models.dart';
import '../../logging/app_logger.dart';
import '../../state/ads_cubit.dart';
import '../../state/daily_cubit.dart';
import '../../state/economy.dart';
import '../../state/progress_cubit.dart';
import '../../state/rewards.dart';
import '../../state/wallet_cubit.dart';
import 'play_tracker.dart';

enum GameStatus { playing, animating, hammerTarget, paused, secondChance, stuck, won, failed }

/// What the UI should react to once (sound, haptics, toasts). Not a state.
enum GameCue {
  exit,
  bump,
  locked,
  shieldCrack,
  hintNoSolution,
  hammerHit,
  hammerBlocked,
  notEnoughCoins,
  action,
  heartTimer,
}

// ---------------------------------------------------------------- events
sealed class GameEvent {
  const GameEvent();
}

class SnakeTapped extends GameEvent {
  const SnakeTapped(this.snakeId, {this.at});
  final int snakeId;

  /// Tapped cell: picks the end a Two-Headed Hydra leaves from.
  final Cell? at;
}

/// A lever, lilypad, switch, stump or gear — or a Hammer target.
class ObstacleTapped extends GameEvent {
  const ObstacleTapped(this.obstacleId, {this.at});
  final int obstacleId;

  /// Tapped cell: picks one Creeping Vine cell for the Hammer.
  final Cell? at;
}

/// A Garden Rock tapped in Hammer mode.
class RockTapped extends ObstacleTapped {
  const RockTapped(super.rockId);
}

class AnimationCompleted extends GameEvent {
  const AnimationCompleted(this.motionId);
  final int motionId;
}

class PreviewStarted extends GameEvent {
  const PreviewStarted(this.snakeId, {this.at});
  final int snakeId;
  final Cell? at;
}

class PreviewEnded extends GameEvent {
  const PreviewEnded();
}

class BoosterPressed extends GameEvent {
  const BoosterPressed(this.booster);
  final Booster booster;
}

class HammerCancelled extends GameEvent {
  const HammerCancelled();
}

class ReviveWithAd extends GameEvent {
  const ReviveWithAd();
}

class ReviveWithCoins extends GameEvent {
  const ReviveWithCoins();
}

class ReviveDeclined extends GameEvent {
  const ReviveDeclined();
}

class DoubleCoinsRequested extends GameEvent {
  const DoubleCoinsRequested();
}

class Paused extends GameEvent {
  const Paused();
}

class Resumed extends GameEvent {
  const Resumed();
}

class Restarted extends GameEvent {
  const Restarted();
}

class _WayFound extends GameEvent {
  const _WayFound(this.way, this.from);
  final WayOut way;

  /// Board the search started from.
  final St from;
}

/// A tap waiting until a wrong move has been shown (input queue of 1).
class QueuedTap extends Equatable {
  const QueuedTap({this.snakeId, this.obstacleId, this.at});
  final int? snakeId;
  final int? obstacleId;
  final Cell? at;
  @override
  List<Object?> get props => [snakeId, obstacleId, at];
}

// ----------------------------------------------------------------- state
class GameState extends Equatable {
  const GameState({
    required this.level,
    required this.attempt,
    required this.status,
    this.motion,
    this.trailing = const [],
    this.pending,
    this.queued,
    this.hintSnakeId,
    this.hintObstacleId,
    this.hintBusy = false,
    this.litSnakeId,
    this.preview,
    this.result,
    this.cue,
    this.cueSeq = 0,
    this.resumeTo = GameStatus.playing,
    this.miniShopFor,
    this.adBusy = false,
  });

  final Level level;

  /// Committed attempt. During a move animation this is still the "before" state.
  final Attempt attempt;
  final GameStatus status;
  final Motion? motion;

  /// Earlier moves that still slide on screen. They are already committed.
  final List<Motion> trailing;

  /// Result of the animating move, applied when the animation completes or
  /// the next tap comes.
  final TapOutcome? pending;

  /// Input queue of 1: the latest tap while a wrong move is shown wins.
  final QueuedTap? queued;
  final int? hintSnakeId;
  final int? hintObstacleId;

  /// A pressed Hint waits for the search (off the known way out).
  final bool hintBusy;

  /// Jungle Night: the last snake that moved.
  final int? litSnakeId;
  final PreviewData? preview;
  final LevelCompleteData? result;
  final GameCue? cue;

  /// Increments with every cue so the same cue twice still triggers the UI.
  final int cueSeq;
  final GameStatus resumeTo;

  /// Booster the player tapped with 0 left; UI shows the mini shop.
  final Booster? miniShopFor;

  /// A rewarded ad is showing; the Second Chance countdown pauses.
  final bool adBusy;

  /// The board a tap acts on: the running move counts as done.
  BoardState get tapBoard => pending?.attempt.board ?? attempt.board;

  /// Snakes sliding away right now, as they were before their move.
  List<Snake> get movingSnakes => [
    for (final m in [...trailing, ?motion])
      if (m.kind == MotionKind.exit || m.kind == MotionKind.slide) ...[
        if (m.snake.id >= 0) m.snake,
        for (final o in m.others) o.snake,
      ],
  ];

  bool get acceptsBoosters => status == GameStatus.playing || status == GameStatus.hammerTarget;

  /// Next snake of the stored solution while the player has followed it.
  int? get solutionNextSnake {
    final h = attempt.history, sol = level.solution;
    if (h.length >= sol.length) return null;
    for (var i = 0; i < h.length; i++) {
      if (h[i] != sol[i]) return null;
    }
    final s = attempt.play.sim.snakeIndex(sol[h.length]);
    return s >= 0 && attempt.board.snakes.containsKey(s) ? s : null;
  }

  GameState copyWith({
    Attempt? attempt,
    GameStatus? status,
    Motion? Function()? motion,
    List<Motion>? trailing,
    TapOutcome? Function()? pending,
    QueuedTap? Function()? queued,
    int? Function()? hintSnakeId,
    int? Function()? hintObstacleId,
    bool? hintBusy,
    int? Function()? litSnakeId,
    PreviewData? Function()? preview,
    LevelCompleteData? Function()? result,
    GameCue? cue,
    GameStatus? resumeTo,
    Booster? Function()? miniShopFor,
    bool? adBusy,
  }) => GameState(
    level: level,
    attempt: attempt ?? this.attempt,
    status: status ?? this.status,
    motion: motion != null ? motion() : this.motion,
    trailing: trailing ?? this.trailing,
    pending: pending != null ? pending() : this.pending,
    queued: queued != null ? queued() : this.queued,
    hintSnakeId: hintSnakeId != null ? hintSnakeId() : this.hintSnakeId,
    hintObstacleId: hintObstacleId != null ? hintObstacleId() : this.hintObstacleId,
    hintBusy: hintBusy ?? this.hintBusy,
    litSnakeId: litSnakeId != null ? litSnakeId() : this.litSnakeId,
    preview: preview != null ? preview() : this.preview,
    result: result != null ? result() : this.result,
    cue: cue ?? this.cue,
    cueSeq: cue != null ? cueSeq + 1 : cueSeq,
    resumeTo: resumeTo ?? this.resumeTo,
    miniShopFor: miniShopFor != null ? miniShopFor() : this.miniShopFor,
    adBusy: adBusy ?? this.adBusy,
  );

  @override
  List<Object?> get props => [
    attempt.st,
    attempt.hearts,
    attempt.shieldCharges,
    attempt.moves,
    attempt.boosterUses,
    attempt.refills,
    attempt.adRevives,
    status,
    motion,
    trailing,
    queued,
    hintSnakeId,
    hintObstacleId,
    hintBusy,
    litSnakeId,
    preview,
    result,
    cueSeq,
    resumeTo,
    miniShopFor,
    adBusy,
  ];
}

// ------------------------------------------------------------------ bloc
class GameBloc extends Bloc<GameEvent, GameState> {
  GameBloc({
    required Level level,
    required this._wallet,
    required this._progress,
    required this._ads,
    required bool hasNextLevel,
    this.tracker,
    this.guidedTaps = false,
    this.savesProgress = true,
    this.daily,
    this.startHearts = AttemptRules.startHearts,
    int? boosterLevel,
    this.parMovesForThreeStars = false,
  }) : _hasNext = hasNextLevel,
       dailyDay = daily?.state.dayKey,
       dailyModifier = daily?.state.modifier,
       boosterLevel = boosterLevel ?? level.number,
       super(
         GameState(
           level: level,
           attempt: Attempt.forLevel(level, hearts: startHearts),
           status: GameStatus.playing,
         ),
       ) {
    _knowSolution();
    if (savesProgress) _wallet.grantTutorialBoosters(level.number);
    on<SnakeTapped>(_onSnakeTapped);
    on<ObstacleTapped>(_onObstacleTapped);
    on<AnimationCompleted>(_onAnimationCompleted);
    on<PreviewStarted>(_onPreviewStarted);
    on<PreviewEnded>((e, emit) => emit(state.copyWith(preview: () => null)));
    on<BoosterPressed>(_onBoosterPressed);
    on<_WayFound>(_onWayFound);
    on<HammerCancelled>((e, emit) {
      if (state.status != GameStatus.hammerTarget) return;
      emit(state.copyWith(status: GameStatus.playing));
      _showStuck(emit);
    });
    on<ReviveWithAd>(_onReviveAd);
    on<ReviveWithCoins>(_onReviveCoins);
    on<ReviveDeclined>((e, emit) {
      // While the revive ad is on screen the choice is already being made.
      if (state.status == GameStatus.secondChance && !state.adBusy) {
        emit(state.copyWith(status: GameStatus.failed));
        tracker?.fail(state.attempt, reason: 'declined');
      }
    });
    on<DoubleCoinsRequested>(_onDouble);
    on<Paused>(_onPaused);
    on<Resumed>((e, emit) {
      if (state.status != GameStatus.paused) return;
      emit(state.copyWith(status: state.resumeTo));
      if (state.status != GameStatus.secondChance) tracker?.resume();
      _showStuck(emit);
    });
    on<Restarted>(_onRestarted);
    on<_MiniShopClosed>((e, emit) => emit(state.copyWith(miniShopFor: () => null)));
    tracker?.start();
  }

  /// An unfinished attempt counts as a quit when the screen closes.
  @override
  Future<void> close() {
    tracker?.quit(state.attempt, reason: 'exit', onSecondChance: state.status == GameStatus.secondChance);
    return super.close();
  }

  /// What the player picked in the "out of boosters" sheet.
  void miniShopChoice(String choice, {required bool canAfford}) {
    final b = state.miniShopFor;
    if (b != null) tracker?.boosterOut(b, choice, canAfford: canAfford);
  }

  final WalletCubit _wallet;
  final ProgressCubit _progress;
  final AdsCubit _ads;
  final bool _hasNext;

  /// FTUE L1: only the next snake of the solution reacts to a tap.
  final bool guidedTaps;

  /// Analytics for this board (null in tests and bot runs).
  final PlayTracker? tracker;

  /// False for bot runs: a win then leaves progress and coins untouched, so
  /// a bot clearing a locked level can't unlock the map or pay out.
  final bool savesProgress;

  /// Set for today's Daily: its ad revive is remembered per day, not per
  /// level number.
  final DailyCubit? daily;

  /// Day and rule this Daily board was opened with. They stay when midnight
  /// passes while it is being played.
  final String? dailyDay;
  final DailyModifier? dailyModifier;

  /// Hearts each attempt starts with (Daily One Heart gives 1).
  final int startHearts;

  /// Level number that decides which boosters are unlocked. The Daily has no
  /// level number of its own, so it uses the player's map progress.
  final int boosterLevel;

  /// Daily Par Moves: three stars only within par.
  final bool parMovesForThreeStars;

  bool get adReviveUsed =>
      daily != null ? daily!.reviveUsedOn(dailyDay!) : _progress.state.adReviveUsed.contains(state.level.number);

  void _markAdRevive() => daily != null ? daily!.markAdRevive(day: dailyDay) : _progress.markAdRevive(state.level.number);

  int _motionSeq = 0;

  /// The winning move has ended, but earlier snakes still slide out.
  int? _endedMotion;

  /// Moves that clear the board from here, or null when not known.
  List<String>? _plan;

  /// The last known plan: a good order to try after the player left it.
  List<String> _guide = const [];

  /// Proven: only a Hammer or a restart can save this board.
  bool _dead = false;
  bool _searching = false;

  /// Board the waiting Hint was asked on. A move made meanwhile drops it.
  St? _hintFrom;

  void _knowSolution() {
    final sol = state.level.solution;
    _guide = sol;
    _plan = sol.isEmpty ? null : sol;
    _dead = false;
  }

  void closeMiniShop() => add(const _MiniShopClosed());

  // ---- taps
  void _onSnakeTapped(SnakeTapped e, Emitter<GameState> emit) {
    switch (state.status) {
      case GameStatus.animating:
        _tapWhileMoving(QueuedTap(snakeId: e.snakeId, at: e.at), emit);
      case GameStatus.hammerTarget:
        _hammerSnake(e.snakeId, emit);
      case GameStatus.playing:
        _play(QueuedTap(snakeId: e.snakeId, at: e.at), emit);
      default:
        break;
    }
  }

  void _onObstacleTapped(ObstacleTapped e, Emitter<GameState> emit) {
    switch (state.status) {
      case GameStatus.animating:
        if (e is! RockTapped) {
          _tapWhileMoving(QueuedTap(obstacleId: e.obstacleId, at: e.at), emit);
        }
      case GameStatus.hammerTarget:
        _hammerObstacle(e.obstacleId, e.at, emit);
      case GameStatus.playing:
        if (e is! RockTapped) _play(QueuedTap(obstacleId: e.obstacleId, at: e.at), emit);
      default:
        break;
    }
  }

  /// Quick taps never wait for a slide: the running move is committed now and
  /// goes on sliding while the new one starts. Only a wrong move holds the
  /// next tap back until it has been shown.
  void _tapWhileMoving(QueuedTap tap, Emitter<GameState> emit) {
    final out = state.pending!, next = out.attempt.board;
    final id = tap.snakeId;
    // Already on its way out: a second tap on it means nothing.
    if (id != null && !next.snakes.containsKey(id)) return;
    final stillSliding = id != null && state.movingSnakes.any((s) => s.id == id);
    if (out.move.kind == MoveKind.bump || out.heartLost || stillSliding || out.attempt.status != AttemptStatus.playing) {
      emit(state.copyWith(queued: () => tap));
      return;
    }
    if (_commitMove(emit, keepSliding: true)) _play(tap, emit);
  }

  /// Applies the running move. False when it ended the play.
  bool _commitMove(Emitter<GameState> emit, {bool keepSliding = false}) {
    final before = state.attempt;
    emit(
      state.copyWith(
        attempt: state.pending!.attempt,
        status: GameStatus.playing,
        trailing: keepSliding ? [...state.trailing, state.motion!] : null,
        motion: () => null,
        pending: () => null,
        queued: () => null,
      ),
    );
    _boardChanged(before);
    return !(_settle(emit) || _showStuck(emit));
  }

  void _play(QueuedTap tap, Emitter<GameState> emit) {
    if (guidedTaps && tap.snakeId != null) {
      final next = state.solutionNextSnake;
      if (next != null && tap.snakeId != next) return;
    }
    final a = state.attempt;
    final TapOutcome out;
    final Snake snake;
    Obstacle? obstacle;
    if (tap.snakeId != null) {
      final s = a.board.snakes[tap.snakeId];
      if (s == null) return;
      snake = s;
      out = a.tapSnake(s.id, at: tap.at);
    } else {
      obstacle = a.board.obstacles.where((o) => o.id == tap.obstacleId).firstOrNull;
      if (obstacle == null || !obstacle.interactive) return;
      snake = Snake(id: -1, body: const [], dir: Dir.up, color: SnakeColor.green);
      out = a.tapObstacle(obstacle.id);
    }
    final m = out.move;
    final moved = m.kind == MoveKind.action &&
        tap.snakeId != null &&
        out.attempt.board.snakes[snake.id]?.head != snake.head;
    final kind = switch (m.kind) {
      MoveKind.exit => MotionKind.exit,
      MoveKind.bump => MotionKind.bump,
      MoveKind.locked => MotionKind.locked,
      MoveKind.action => moved ? MotionKind.slide : MotionKind.action,
    };
    final motion = Motion(
      id: ++_motionSeq,
      kind: kind,
      snake: snake,
      lane: m.lane,
      others: [for (final p in m.parts) if (p.snake.id != snake.id) p],
      obstacle: obstacle,
      lockReason: m.lockReason,
      board: a.board,
    );
    final ids = motion.snakeIds.toSet();
    emit(
      state.copyWith(
        status: GameStatus.animating,
        motion: () => motion,
        // One snake is never drawn by two motions.
        trailing: [
          for (final t in state.trailing)
            if (!t.snakeIds.any(ids.contains)) t,
        ],
        pending: () => out,
        preview: () => null,
        // A hint stays until the player acts on the board.
        hintSnakeId: m.countsAsMove ? () => null : null,
        hintObstacleId: m.countsAsMove ? () => null : null,
        litSnakeId: m.countsAsMove && snake.id >= 0 ? () => snake.id : null,
        cue: out.shieldAbsorbed
            ? GameCue.shieldCrack
            : out.heartLost && m.kind != MoveKind.bump
            ? GameCue.heartTimer
            : switch (kind) {
                MotionKind.exit => GameCue.exit,
                MotionKind.bump => GameCue.bump,
                MotionKind.locked => GameCue.locked,
                MotionKind.slide || MotionKind.action => GameCue.action,
              },
      ),
    );
  }

  void _onAnimationCompleted(AnimationCompleted e, Emitter<GameState> emit) {
    if (state.trailing.any((m) => m.id == e.motionId)) {
      emit(state.copyWith(trailing: [for (final m in state.trailing) if (m.id != e.motionId) m]));
      final waiting = state.status == GameStatus.animating && state.motion?.id == _endedMotion;
      if (waiting && state.trailing.isEmpty) _commitMove(emit);
      return;
    }
    if (state.status != GameStatus.animating || state.motion?.id != e.motionId) return;
    // The win shows when the last snake is really gone.
    if (state.trailing.isNotEmpty && state.pending!.attempt.status == AttemptStatus.won) {
      _endedMotion = e.motionId;
      return;
    }
    final queued = state.queued;
    if (_commitMove(emit) && queued != null) _play(queued, emit);
  }

  /// Win check first, then hearts. Returns true when play stopped.
  bool _settle(Emitter<GameState> emit) {
    switch (state.attempt.status) {
      case AttemptStatus.won:
        _win(emit);
        return true;
      case AttemptStatus.outOfHearts:
        // Never sell a heart for a board that can't be won.
        if (_showStuck(emit)) return true;
        final canAd = !adReviveUsed;
        final canRefill = state.attempt.refillsLeft > 0;
        emit(
          state.copyWith(
            status: (canAd || canRefill) ? GameStatus.secondChance : GameStatus.failed,
            queued: () => null,
            hintSnakeId: () => null,
            hintObstacleId: () => null,
          ),
        );
        tracker?.outOfHearts(state.attempt, adOffered: canAd, refillOffered: canRefill);
        if (canAd) _ads.offered('revive');
        if (!canAd && !canRefill) tracker?.fail(state.attempt, reason: 'no_options');
        return true;
      case AttemptStatus.playing:
        return false;
    }
  }

  void _win(Emitter<GameState> emit) {
    final lv = state.level;
    var stars = state.attempt.stars;
    if (parMovesForThreeStars && stars == 3 && state.attempt.moves > lv.parMoves) stars = 2;
    final rec = savesProgress
        ? _progress.levelWon(lv.number, stars)
        : const ClearRecord(firstClear: false, firstThreeStar: false);
    final rushNext = rec.firstClear && Rewards.rushAfter(lv.number);
    if (rushNext) _progress.setPendingRush(lv.number);
    final clear = rec.firstClear ? Economy.clearCoins(lv.tag) : 0;
    final bonus = rec.firstThreeStar ? Economy.threeStarBonus : 0;
    _wallet.earn(clear + bonus, source: 'level_clear');
    // Baskets come with the first clear only, so a replay can't pay twice.
    final basket = rec.firstClear ? Rewards.basketFor(lv.number) : null;
    if (basket != null) {
      _wallet.earn(basket.coins, source: basket.isChest ? 'chest' : 'gift');
      basket.boosters.forEach(_wallet.grantBooster);
      tracker?.gift(chest: basket.isChest, coins: basket.coins);
    }
    tracker?.win(state.attempt, firstClear: rec.firstClear);
    if (clear > 0) _ads.offered('win_2x');
    emit(
      state.copyWith(
        status: GameStatus.won,
        hintSnakeId: () => null,
        hintObstacleId: () => null,
        result: () => LevelCompleteData(
          level: lv.number,
          stars: stars,
          clearCoins: clear,
          starBonus: bonus,
          canDouble: clear > 0,
          doubled: false,
          hasNext: _hasNext,
          gift: basket == null
              ? null
              : GiftBasketData(
                  level: basket.level,
                  coins: basket.coins,
                  boosters: basket.boosters,
                  isChest: basket.isChest,
                ),
          rushNext: rushNext,
        ),
      ),
    );
  }

  // ---- Magic Stone Hammer
  void _hammerObstacle(int id, Cell? at, Emitter<GameState> emit) {
    final a = state.attempt;
    if (!a.canHammerObstacle(id, cell: at)) {
      emit(state.copyWith(cue: GameCue.hammerBlocked));
      return;
    }
    // Paid when it lands, so cancelling target mode is free.
    _wallet.consumeBooster(Booster.hammer);
    tracker?.booster(Booster.hammer, state.attempt);
    emit(
      state.copyWith(
        attempt: a.hammerObstacle(id, cell: at),
        status: GameStatus.playing,
        cue: GameCue.hammerHit,
        hintSnakeId: () => null,
        hintObstacleId: () => null,
      ),
    );
    _dead = false;
    _boardChanged(a);
    _settle(emit);
  }

  void _hammerSnake(int snakeId, Emitter<GameState> emit) {
    final a = state.attempt;
    if (!a.board.snakes.containsKey(snakeId)) return;
    if (!a.canHammerSnake(snakeId)) {
      emit(state.copyWith(cue: GameCue.hammerBlocked));
      return;
    }
    _wallet.consumeBooster(Booster.hammer);
    tracker?.booster(Booster.hammer, state.attempt);
    emit(
      state.copyWith(
        attempt: a.hammerSnake(snakeId),
        status: GameStatus.playing,
        cue: GameCue.hammerHit,
        hintSnakeId: () => null,
        hintObstacleId: () => null,
      ),
    );
    _dead = false;
    _boardChanged(a);
    _settle(emit);
  }

  // ---- preview
  void _onPreviewStarted(PreviewStarted e, Emitter<GameState> emit) {
    if (state.status != GameStatus.playing) return;
    final s = state.attempt.board.snakes[e.snakeId];
    if (s == null) return;
    emit(
      state.copyWith(
        preview: () => PreviewData(snakeId: s.id, lane: state.attempt.preview(s.id, at: e.at)),
        litSnakeId: () => s.id,
      ),
    );
  }

  // ---- boosters
  void _onBoosterPressed(BoosterPressed e, Emitter<GameState> emit) {
    final b = e.booster;
    if (b == Booster.hammer && state.status == GameStatus.hammerTarget) {
      emit(state.copyWith(status: GameStatus.playing));
      _showStuck(emit);
      return;
    }
    if (!state.acceptsBoosters || state.hintBusy) return;
    if (!Economy.isUnlocked(b, boosterLevel)) return;
    if (state.attempt.capReached(b)) return;
    if (b == Booster.shield && state.attempt.shieldActive) return;
    if (_wallet.state.count(b) <= 0) {
      emit(state.copyWith(miniShopFor: () => b));
      return;
    }
    switch (b) {
      case Booster.hint:
        _startHint(emit);
      case Booster.shield:
        _wallet.consumeBooster(b);
        tracker?.booster(Booster.shield, state.attempt);
        emit(state.copyWith(attempt: state.attempt.useShield()));
      case Booster.hammer:
        // Charged when a target is picked, so cancelling is free.
        emit(state.copyWith(status: GameStatus.hammerTarget));
    }
  }

  void _startHint(Emitter<GameState> emit) {
    final plan = _plan;
    if (plan != null && plan.isNotEmpty) {
      _giveHint(plan.first, emit);
      return;
    }
    _hintFrom = state.attempt.st;
    emit(state.copyWith(hintBusy: true));
    _search();
  }

  void _giveHint(String? move, Emitter<GameState> emit) {
    final t = move == null ? null : state.attempt.targetOf(move);
    if (t == null) {
      // No way found from here: tell the player, keep the Hint.
      tracker?.hintFail();
      emit(state.copyWith(hintBusy: false, cue: GameCue.hintNoSolution));
      return;
    }
    _wallet.consumeBooster(Booster.hint);
    tracker?.booster(Booster.hint, state.attempt);
    emit(
      state.copyWith(
        attempt: state.attempt.hintUsed(),
        hintBusy: false,
        hintSnakeId: () => t.snakeId,
        hintObstacleId: () => t.obstacleId,
      ),
    );
  }

  // ---- way out: Hint and the Stuck sheet

  /// Call after every committed change of the board. While the player follows
  /// the plan nothing needs searching; off it, a search finds a new one or
  /// proves the board can't be cleared.
  void _boardChanged(Attempt before) {
    final a = state.attempt;
    if (identical(a.st, before.st)) return; // a locked tap
    final plan = _plan;
    if (plan != null && plan.isNotEmpty && a.history.length == before.history.length + 1 && a.history.last == plan.first) {
      final s = a.play.sim.snakeIndex(plan.first);
      // A Two-Headed Hydra may have left by the other end.
      if (s < 0 || !a.play.lv.snakes[s].hydra) {
        _plan = plan.sublist(1);
        return;
      }
    }
    if (plan != null) _guide = plan;
    _plan = null;
    if (!_dead && a.status != AttemptStatus.won && a.play.canGetStuck) _search();
  }

  /// One search at a time; when it ends on an old board, the current one is
  /// searched next.
  void _search() {
    if (_searching) return;
    _searching = true;
    final a = state.attempt;
    void found(WayOut way) {
      if (!isClosed) add(_WayFound(way, a.st));
    }

    if (!useIsolateForHint) {
      found(a.wayOut(plan: _guide));
      return;
    }
    _searchAside(a.play, a.st, _guide).then(found, onError: (Object _) => found(WayOut.unknown));
  }

  /// Off the UI isolate, so a hard board never drops frames. Static: the
  /// closure must not carry the bloc along.
  static Future<WayOut> _searchAside(PlayLevel play, St st, List<String> plan) =>
      Isolate.run(() => Attempt.resume(play, st).wayOut(plan: plan));

  /// Tests run the solver inline (no isolates in fake async).
  static bool useIsolateForHint = true;

  void _onWayFound(_WayFound e, Emitter<GameState> emit) {
    _searching = false;
    final a = state.attempt;
    final current = identical(e.from, a.st);
    final hintWaits = state.hintBusy && identical(_hintFrom, a.st) && state.acceptsBoosters;
    if (state.hintBusy && !hintWaits) emit(state.copyWith(hintBusy: false));
    if (!current) {
      final over = state.status == GameStatus.won || state.status == GameStatus.failed;
      if (hintWaits || (!over && !_dead && _plan == null && a.play.canGetStuck)) _search();
      return;
    }
    if (e.way.outlook == Outlook.stuck) {
      _dead = true;
      if (hintWaits) emit(state.copyWith(hintBusy: false));
      AppLogger.instance.error('game', LogCodes.gameSoftLock, 'no way to win from here', {
        'level': state.level.number,
        'moves': a.moves,
        'history': a.history.join(' '),
      });
      tracker?.softlock(a);
      _showStuck(emit);
      return;
    }
    _plan = e.way.path;
    if (hintWaits) _giveHint(e.way.first, emit);
  }

  /// Shows the Stuck sheet when the board is proven dead and nothing else is
  /// going on. A move, a pause or Hammer mode is finished first.
  bool _showStuck(Emitter<GameState> emit) {
    final s = state.status;
    if (!_dead || !(s == GameStatus.playing || (s == GameStatus.secondChance && !state.adBusy))) return false;
    emit(
      state.copyWith(
        status: GameStatus.stuck,
        queued: () => null,
        preview: () => null,
        hintSnakeId: () => null,
        hintObstacleId: () => null,
        miniShopFor: () => null,
      ),
    );
    tracker?.pause();
    return true;
  }

  // ---- second chance
  Future<void> _onReviveAd(ReviveWithAd e, Emitter<GameState> emit) async {
    if (state.status != GameStatus.secondChance || state.adBusy) return;
    if (adReviveUsed) return;
    emit(state.copyWith(adBusy: true));
    final rewarded = await _ads.showRewarded('revive');
    // The popup may have closed meanwhile (restart, leaving the level).
    if (!rewarded || state.status != GameStatus.secondChance) {
      emit(state.copyWith(adBusy: false));
      return;
    }
    _markAdRevive();
    tracker?.revive('ad');
    emit(
      state.copyWith(
        attempt: state.attempt.reviveWithAd(),
        status: GameStatus.playing,
        adBusy: false,
      ),
    );
    _showStuck(emit);
  }

  void _onReviveCoins(ReviveWithCoins e, Emitter<GameState> emit) {
    if (state.status != GameStatus.secondChance || state.attempt.refillsLeft <= 0) return;
    if (!_wallet.spend(AttemptRules.refillCost, sink: 'heart_refill')) {
      emit(state.copyWith(cue: GameCue.notEnoughCoins));
      return;
    }
    tracker?.revive('coins');
    emit(state.copyWith(attempt: state.attempt.refillHeart(), status: GameStatus.playing));
    _showStuck(emit);
  }

  Future<void> _onDouble(DoubleCoinsRequested e, Emitter<GameState> emit) async {
    final r = state.result;
    if (state.status != GameStatus.won || r == null || !r.canDouble || state.adBusy) return;
    emit(state.copyWith(adBusy: true));
    final rewarded = await _ads.showRewarded('win_2x');
    if (rewarded) {
      _wallet.earn(r.clearCoins, source: 'win_2x');
    }
    emit(
      state.copyWith(
        adBusy: false,
        result: () => rewarded ? r.copyWith(canDouble: false, doubled: true) : r,
      ),
    );
  }

  // ---- pause / restart
  void _onPaused(Paused e, Emitter<GameState> emit) {
    final s = state.status;
    if (s != GameStatus.playing && s != GameStatus.hammerTarget && s != GameStatus.animating) {
      return;
    }
    // An animating move is finished first so pause never leaves a half-move.
    if (s == GameStatus.animating) {
      final before = state.attempt;
      emit(
        state.copyWith(
          attempt: state.pending!.attempt,
          motion: () => null,
          pending: () => null,
          queued: () => null,
          status: GameStatus.playing,
        ),
      );
      _boardChanged(before);
      if (_settle(emit)) return;
    }
    emit(
      state.copyWith(
        status: GameStatus.paused,
        // Picking a Hammer target goes on after the pause.
        resumeTo: s == GameStatus.hammerTarget ? s : GameStatus.playing,
        preview: () => null,
      ),
    );
    tracker?.pause();
  }

  void _onRestarted(Restarted e, Emitter<GameState> emit) {
    tracker?.quit(state.attempt, reason: 'restart', onSecondChance: state.status == GameStatus.secondChance);
    // New attempt; the per-level ad revive flag deliberately survives restarts.
    emit(
      GameState(
        level: state.level,
        attempt: Attempt.forLevel(state.level, hearts: startHearts),
        status: GameStatus.playing,
        cueSeq: state.cueSeq,
      ),
    );
    _knowSolution();
    tracker?.start(retry: true);
  }
}

class _MiniShopClosed extends GameEvent {
  const _MiniShopClosed();
}
