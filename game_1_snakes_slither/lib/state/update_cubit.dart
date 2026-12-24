import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../contracts/app_info.dart';
import '../services/remote_config.dart';

class UpdateState extends Equatable {
  const UpdateState({required this.latest, required this.minimum, this.laterThisLaunch = false});

  /// Newest build on Google Play and the oldest one still allowed to play.
  final int latest;
  final int minimum;

  /// "Later" was tapped: quiet until the next launch.
  final bool laterThisLaunch;

  bool get available => latest > appBuild;

  /// This build is below the minimum: the popup cannot be closed.
  bool get forced => minimum > appBuild;
  bool get show => forced || (available && !laterThisLaunch);

  @override
  List<Object?> get props => [latest, minimum, laterThisLaunch];
}

/// Offers an update when Remote Config names a newer build than this one.
/// Once the player has updated, this build is the newest and it stays quiet.
class UpdateCubit extends Cubit<UpdateState> {
  UpdateCubit({int? latest, int? minimum})
    : super(
        UpdateState(
          latest: latest ?? RemoteValues.i('latest_version_code'),
          minimum: minimum ?? RemoteValues.i('min_version_code'),
        ),
      );

  /// Analytics hook: `update_prompt`, `update_click`.
  void Function(String name, Map<String, Object> params)? onTrack;
  bool _tracked = false;

  void shown() {
    if (_tracked) return;
    _tracked = true;
    onTrack?.call('update_prompt', {'from_build': appBuild, 'to_build': state.latest, 'forced': state.forced ? 1 : 0});
  }

  void updateTapped() => onTrack?.call('update_click', {'from_build': appBuild, 'to_build': state.latest});

  void later() {
    if (state.forced) return;
    emit(UpdateState(latest: state.latest, minimum: state.minimum, laterThisLaunch: true));
  }
}
