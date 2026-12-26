import 'package:flutter_bloc/flutter_bloc.dart';

import '../contracts/view_models.dart';
import '../data/save_store.dart';
import '../data/save_values.dart';

class SettingsCubit extends Cubit<SettingsData> {
  SettingsCubit(this._store) : super(_load(_store));

  static const _key = 'settings';
  final SaveStore _store;

  static SettingsData _load(SaveStore s) {
    final j = s.read(_key) ?? const {};
    bool b(String k, bool d) => j.boolAt(k) ?? d;
    return SettingsData(
      sound: b('sound', true),
      music: b('music', true),
      haptics: b('haptics', true),
      colourBlind: b('colourBlind', false),
      reducedMotion: b('reducedMotion', false),
      brightNights: b('brightNights', false),
      batterySaver: b('batterySaver', false),
      // On by default (06 §5.6); the player can turn it off in Settings.
      shareDiagnostics: b('shareDiagnostics', true),
      language: j.stringAt('language') ?? 'en',
    );
  }

  @override
  void onChange(Change<SettingsData> change) {
    super.onChange(change);
    final s = change.nextState;
    _store.write(_key, {
      'sound': s.sound,
      'music': s.music,
      'haptics': s.haptics,
      'colourBlind': s.colourBlind,
      'reducedMotion': s.reducedMotion,
      'brightNights': s.brightNights,
      'batterySaver': s.batterySaver,
      'shareDiagnostics': s.shareDiagnostics,
      'language': s.language,
    });
  }

  void toggle(SettingKey k) => emit(state.toggled(k));

  void setLanguage(String code) {
    if (const {'en', 'gu', 'hi'}.contains(code)) emit(state.withLanguage(code));
  }
}
