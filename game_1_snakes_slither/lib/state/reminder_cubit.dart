import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/save_store.dart';
import '../data/save_values.dart';
import '../services/analytics.dart';
import '../services/reminder_service.dart';
import '../services/time_guard.dart';
import 'compliance_cubit.dart';
import 'daily_cubit.dart';
import 'reminder_plan.dart';
import 'streak_cubit.dart';

class ReminderState extends Equatable {
  const ReminderState({this.available = false, this.enabled = false, this.asked = false});

  /// This phone can show reminders and the player is 13 or older.
  final bool available;
  final bool enabled;

  /// The question after a Daily win was answered, or the switch was used.
  final bool asked;

  bool get shouldAsk => available && !enabled && !asked;

  ReminderState copyWith({bool? available, bool? enabled, bool? asked}) => ReminderState(
    available: available ?? this.available,
    enabled: enabled ?? this.enabled,
    asked: asked ?? this.asked,
  );

  @override
  List<Object?> get props => [available, enabled, asked];
}

/// Title and body in the player's language.
typedef ReminderTexts = (String title, String body) Function(PlannedReminder r);

/// Daily and streak reminders: off until the player says yes, never for
/// under-13s. Every change of the Daily or the streak makes a new plan.
class ReminderCubit extends Cubit<ReminderState> {
  ReminderCubit(
    this._store,
    this._service,
    this._time,
    this._daily,
    this._streak,
    this._compliance, {
    required this.texts,
    required this.channelName,
  }) : super(_load(_store, _service, _compliance.state)) {
    _subs = [
      _daily.stream.listen((_) => sync()),
      _streak.stream.listen((_) => sync()),
      _compliance.stream.listen((c) {
        emit(state.copyWith(available: _availableFor(_service, c)));
        sync();
      }),
    ];
  }

  static const _key = 'reminders';
  final SaveStore _store;
  final ReminderService _service;
  final TimeGuard _time;
  final DailyCubit _daily;
  final StreakCubit _streak;
  final ComplianceCubit _compliance;
  final ReminderTexts texts;
  final String Function() channelName;
  late final List<StreamSubscription<Object?>> _subs;

  /// Analytics hook (reminder_set).
  Track? onTrack;

  /// The player tapped a reminder.
  void Function(String payload)? onOpen;

  static bool _availableFor(ReminderService s, ComplianceState c) => s.supported && c.ageGateDone && !c.underAge;

  static ReminderState _load(SaveStore s, ReminderService service, ComplianceState c) {
    final j = s.read(_key) ?? const {};
    return ReminderState(
      available: _availableFor(service, c),
      enabled: j.boolAt('enabled') ?? false,
      asked: j.boolAt('asked') ?? false,
    );
  }

  void _save({List<DateTime>? plan, String? firedDayKey}) {
    final j = _store.read(_key) ?? const {};
    _store.write(_key, {
      'enabled': state.enabled,
      'asked': state.asked,
      'plan': plan?.map((d) => d.millisecondsSinceEpoch).toList() ?? j['plan'] ?? const [],
      'firedDayKey': firedDayKey ?? j['firedDayKey'],
    });
  }

  bool _started = false;
  bool _waitingForSystem = false;

  /// Call when the game is on screen: at start and on every return. Android
  /// also starts the app unseen just to show a reminder, and planning then
  /// would remove the reminder being shown.
  Future<void> onVisible() async {
    if (!state.available) return;
    if (!_started) {
      _started = true;
      await _service.start((p) => onOpen?.call(p));
    }
    final opened = await _service.launchPayload();
    if (isClosed) return;
    if (opened != null) onOpen?.call(opened);

    final allowed = await _service.allowed();
    if (isClosed) return;
    if (_waitingForSystem) {
      _waitingForSystem = false;
      if (allowed) _set(true, via: 'system');
    } else if (state.enabled && !allowed) {
      // Switched off in the phone's settings: show the switch as it is.
      _set(false, via: 'system');
    }
    await sync();
  }

  void _set(bool on, {required String via}) {
    emit(state.copyWith(enabled: on, asked: true));
    _save();
    onTrack?.call('reminder_set', {'on': on ? 1 : 0, 'via': via});
  }

  /// Returns false when Android blocks notifications for the game.
  Future<bool> turnOn({required String via}) async {
    if (!state.available) return false;
    final ok = await _service.requestPermission();
    if (isClosed) return ok;
    _set(ok, via: via);
    await sync();
    return ok;
  }

  Future<void> turnOff({required String via}) async {
    _set(false, via: via);
    await sync();
  }

  /// Coming back with notifications allowed then turns reminders on.
  Future<void> openSystemSettings() {
    _waitingForSystem = true;
    return _service.openSystemSettings();
  }

  bool _busy = false;
  bool _again = false;

  /// Plans again from today's state. Calls made meanwhile run once after.
  Future<void> sync() async {
    if (!_started || isClosed) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        await _plan();
      } while (_again && !isClosed);
    } finally {
      _busy = false;
    }
  }

  Future<void> _plan() async {
    final now = _time.clock.now();
    final j = _store.read(_key) ?? const {};
    // A planned time that has passed was shown: that day has had its one.
    var fired = j.stringAt('firedDayKey');
    for (final ms in j.listAt<int>('plan')) {
      final at = DateTime.fromMillisecondsSinceEpoch(ms);
      final key = TimeGuard.keyOf(at);
      if (!at.isAfter(now) && (fired == null || key.compareTo(fired) > 0)) fired = key;
    }
    final plan = state.available && state.enabled
        ? ReminderPlan.build(
            now: now,
            todayKey: _time.dayKey(),
            daily: _daily.state,
            streak: _streak.state,
            modifierFor: _daily.modifierFor,
            firedDayKey: fired,
          )
        : const <PlannedReminder>[];
    _save(plan: [for (final r in plan) r.when], firedDayKey: fired);
    await _service.replaceAll([
      for (final r in plan)
        if (texts(r) case (final title, final body))
          ReminderMessage(
            when: r.when,
            title: title,
            body: body,
            payload: '${r.kind.name}|${TimeGuard.keyOf(r.when)}',
          ),
    ], channelName: channelName());
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
