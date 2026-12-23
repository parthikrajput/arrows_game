import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

import '../data/save_store.dart';
import '../logging/app_logger.dart';
import '../services/cloud_save_service.dart';
import 'progress_cubit.dart';
import 'wallet_cubit.dart';

class AccountState extends Equatable {
  const AccountState({
    this.available = false,
    this.linked = false,
    this.busy = false,
    this.conflict,
    this.lastBackup,
    this.linkFailed = false,
  });

  /// The Settings row shows: Firebase + Play Games ids present, player 13+.
  final bool available;

  /// Signed in with Play Games; the save is backed up to the cloud.
  final bool linked;
  final bool busy;

  /// The Play Games account already has a save: the player picks one.
  final CloudSave? conflict;
  final DateTime? lastBackup;

  /// The last tap on "Link" did not finish (shown once in Settings).
  final bool linkFailed;

  AccountState copyWith({
    bool? available,
    bool? linked,
    bool? busy,
    CloudSave? Function()? conflict,
    DateTime? lastBackup,
    bool? linkFailed,
  }) => AccountState(
    available: available ?? this.available,
    linked: linked ?? this.linked,
    busy: busy ?? this.busy,
    conflict: conflict == null ? this.conflict : conflict(),
    lastBackup: lastBackup ?? this.lastBackup,
    linkFailed: linkFailed ?? this.linkFailed,
  );

  @override
  List<Object?> get props => [available, linked, busy, conflict, lastBackup, linkFailed];
}

/// Play Games account link and cloud save (shared standard: anonymous first,
/// Google link later; on a link conflict the player keeps one save, never a
/// merge; under-13 players get no link).
class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._store, this._backend, {required this.allowed, required this.onRestored, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const AccountState());

  final SaveStore _store;
  final CloudBackend _backend;

  /// Age gate answered and 13+ (Families policy: children stay anonymous).
  final bool Function() allowed;

  /// Called after a cloud save was written into the store, so the game can
  /// reload every cubit from it.
  final Future<void> Function() onRestored;
  final DateTime Function() _now;

  /// Save sections that follow the player between devices. Device-only data
  /// stays out: consent and age answer, settings, ad pacing, purchases
  /// (restored from the store), trusted time, perf and intro.
  static const syncedSections = ['progress', 'wallet', 'streak', 'daily', 'wheel', 'shop', 'tutorial'];

  /// Uploads at most this often while playing; going to the background
  /// always uploads what is pending.
  static const backupGap = Duration(seconds: 60);

  bool _dirty = false;
  Timer? _later;

  /// Stage B, after the intro: quiet link when Play Games is already
  /// signed in, never a sign-in sheet.
  Future<void> start() async {
    refreshAvailability();
    _started = true;
    if (!state.available) return;
    if (_backend.linked) {
      emit(state.copyWith(linked: true));
      return;
    }
    await link(silent: true);
  }

  /// [start] has run (Firebase up, intro over).
  bool _started = false;

  /// Age gate just answered, or Firebase came up. On a fresh install the
  /// age question comes after the launch attempt, so the quiet link (and a
  /// cloud restore) runs here instead.
  void refreshAvailability() {
    final on = _backend.available && allowed();
    if (on == state.available) return;
    emit(state.copyWith(available: on, linked: on && _backend.linked));
    if (on && _started && !state.linked) unawaited(link(silent: true));
  }

  /// Settings → "Link Google Play Games", or the quiet launch attempt.
  Future<void> link({bool silent = false}) async {
    if (!state.available || state.busy || state.linked) return;
    emit(state.copyWith(busy: true, linkFailed: false));
    final r = await _backend.link(silent: silent);
    if (isClosed) return;
    switch (r.outcome) {
      case LinkOutcome.linked:
        emit(state.copyWith(busy: false, linked: true));
        await backup(force: true);
      case LinkOutcome.conflict:
        final cloud = r.cloud!;
        // A brand-new device save has nothing to lose: restore without asking.
        if (_localSummary().highestCleared == 0 && cloud.highestCleared > 0) {
          emit(state.copyWith(busy: false, linked: true));
          await _restore(cloud);
        } else {
          emit(state.copyWith(busy: false, linked: true, conflict: () => cloud));
        }
      case LinkOutcome.cancelled:
        emit(state.copyWith(busy: false));
      case LinkOutcome.failed:
        emit(state.copyWith(busy: false, linkFailed: !silent));
    }
  }

  /// The player's answer to the conflict dialog.
  Future<void> resolveConflict({required bool keepCloud}) async {
    final cloud = state.conflict;
    if (cloud == null) return;
    emit(state.copyWith(conflict: () => null));
    if (keepCloud) {
      await _restore(cloud);
    } else {
      await backup(force: true);
    }
  }

  Future<void> _restore(CloudSave cloud) async {
    for (final s in syncedSections) {
      final j = cloud.sections[s];
      if (j != null) await _store.write(s, j);
    }
    await _store.backup();
    await _store.flush();
    AppLogger.instance.info('account', LogCodes.cloudRestored, 'cloud save restored', {'level': cloud.highestCleared});
    await onRestored();
    _dirty = false;
    if (!isClosed) emit(state.copyWith(lastBackup: cloud.savedAt));
  }

  /// Progress changed: upload soon. [force] uploads now (link, app pause).
  Future<void> backup({bool force = false}) async {
    if (!state.linked || state.conflict != null) return;
    _dirty = true;
    final last = state.lastBackup;
    if (!force && last != null && _now().difference(last) < backupGap) {
      _later ??= Timer(backupGap - _now().difference(last), () {
        _later = null;
        unawaited(backup(force: true));
      });
      return;
    }
    _later?.cancel();
    _later = null;
    if (!_dirty) return;
    _dirty = false;
    final ok = await _backend.save(_snapshot());
    if (isClosed) return;
    if (ok) {
      emit(state.copyWith(lastBackup: _now()));
    } else {
      _dirty = true;
    }
  }

  /// App going to the background: upload only if something changed.
  Future<void> flush() async {
    if (_dirty) await backup(force: true);
  }

  CloudSave _snapshot() {
    final sections = <String, Map<String, dynamic>>{for (final s in syncedSections) s: ?_store.read(s)};
    final sum = _localSummary();
    return CloudSave(
      sections: sections,
      highestCleared: sum.highestCleared,
      totalStars: sum.totalStars,
      coins: sum.coins,
    );
  }

  ({int highestCleared, int totalStars, int coins}) _localSummary() {
    final p = _store.read('progress');
    final w = _store.read('wallet');
    final progress = p == null ? const ProgressState() : ProgressState.fromJson(p);
    return (
      highestCleared: progress.highestCleared,
      totalStars: progress.totalStars(),
      coins: w == null ? 0 : WalletState.fromJson(w).coins,
    );
  }

  @override
  Future<void> close() {
    _later?.cancel();
    return super.close();
  }
}
