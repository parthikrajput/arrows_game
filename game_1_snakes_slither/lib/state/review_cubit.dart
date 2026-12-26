import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/save_store.dart';
import '../data/save_values.dart';

/// One review the player wrote, kept until the upload succeeds.
class ReviewDraft extends Equatable {
  const ReviewDraft({
    required this.rating,
    required this.comment,
    required this.level,
    required this.levelsPlayed,
    required this.locale,
  });

  final int rating;
  final String comment;

  /// Level just cleared when the review was written.
  final int level;
  final int levelsPlayed;
  final String locale;

  Map<String, dynamic> toJson() => {
    'rating': rating,
    'comment': comment,
    'level': level,
    'levelsPlayed': levelsPlayed,
    'locale': locale,
  };

  static ReviewDraft? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final rating = raw['rating'];
    if (rating is! int) return null;
    return ReviewDraft(
      rating: rating,
      comment: '${raw['comment'] ?? ''}',
      level: raw.intAt('level') ?? 0,
      levelsPlayed: raw.intAt('levelsPlayed') ?? 0,
      locale: '${raw['locale'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [rating, comment, level, levelsPlayed, locale];
}

class ReviewState extends Equatable {
  const ReviewState({
    this.levelsPlayed = 0,
    this.nextPromptAt = ReviewCubit.firstPromptAt,
    this.submitted = false,
    this.pending,
  });

  /// Level wins on the map (replays count too, the Daily Puzzle does not).
  final int levelsPlayed;

  /// The review popup opens once [levelsPlayed] reaches this.
  final int nextPromptAt;

  /// The player sent a review: the popup never opens again.
  final bool submitted;

  /// A sent review that has not reached the server yet.
  final ReviewDraft? pending;

  bool get due => !submitted && levelsPlayed >= nextPromptAt;

  ReviewState copyWith({
    int? levelsPlayed,
    int? nextPromptAt,
    bool? submitted,
    ReviewDraft? pending,
    bool clearPending = false,
  }) => ReviewState(
    levelsPlayed: levelsPlayed ?? this.levelsPlayed,
    nextPromptAt: nextPromptAt ?? this.nextPromptAt,
    submitted: submitted ?? this.submitted,
    pending: clearPending ? null : (pending ?? this.pending),
  );

  @override
  List<Object?> get props => [levelsPlayed, nextPromptAt, submitted, pending];
}

/// When to ask for a game review: first after 5 levels played, then, while
/// the player keeps closing it, again every 10 more levels. Once a review is
/// sent it is never asked again.
class ReviewCubit extends Cubit<ReviewState> {
  ReviewCubit(this._store, {required this.allowed, this.upload}) : super(_load(_store));

  static const firstPromptAt = 5;
  static const repromptEvery = 10;
  static const maxCommentLength = 500;
  static const _key = 'review';

  final SaveStore _store;

  /// Age question answered and 13+. A review is free text stored under an
  /// online id, so children are never asked and nothing of theirs is sent.
  final bool Function() allowed;

  /// Sends a review to the server; true once it is stored.
  final Future<bool> Function(ReviewDraft draft)? upload;

  /// Analytics hook: `review_prompt`, `review_dismiss`, `review_submit`.
  void Function(String name, Map<String, Object> params)? onTrack;

  bool _uploading = false;

  static ReviewState _load(SaveStore store) {
    final raw = store.read(_key);
    if (raw == null) return const ReviewState();
    return ReviewState(
      levelsPlayed: raw.intAt('levelsPlayed') ?? 0,
      nextPromptAt: raw.intAt('nextPromptAt') ?? firstPromptAt,
      submitted: raw['submitted'] == true,
      pending: ReviewDraft.fromJson(raw['pending']),
    );
  }

  /// Time to show the popup to this player.
  bool get due => state.due && allowed();

  /// Call once per won map level.
  void recordLevelPlayed() => emit(state.copyWith(levelsPlayed: state.levelsPlayed + 1));

  /// The popup is on screen.
  void shown() => onTrack?.call('review_prompt', {'levels_played': state.levelsPlayed});

  /// Closed without a review: ask again after [repromptEvery] more levels.
  void dismissed() {
    if (state.submitted) return;
    onTrack?.call('review_dismiss', {'levels_played': state.levelsPlayed});
    emit(state.copyWith(nextPromptAt: state.levelsPlayed + repromptEvery));
  }

  /// Sends the review. The popup is done for good even if the upload has to
  /// wait for the network: the draft is kept and sent again on later launches.
  Future<void> submit({
    required int rating,
    required String comment,
    required int level,
    required String locale,
  }) async {
    if (state.submitted || !allowed()) return;
    final text = comment.trim();
    final draft = ReviewDraft(
      rating: rating.clamp(1, 5),
      comment: text.length > maxCommentLength ? text.substring(0, maxCommentLength) : text,
      level: level,
      levelsPlayed: state.levelsPlayed,
      locale: locale,
    );
    onTrack?.call('review_submit', {'rating': draft.rating, 'has_comment': draft.comment.isEmpty ? 0 : 1});
    emit(state.copyWith(submitted: true, pending: draft));
    await retryPending();
  }

  /// Uploads a review that is still waiting (also called at launch).
  Future<void> retryPending() async {
    final draft = state.pending;
    final send = upload;
    if (draft == null || _uploading) return;
    if (!allowed()) {
      // Written by a child before the popup was limited to 13+: forget it.
      emit(state.copyWith(clearPending: true));
      return;
    }
    if (send == null) return;
    _uploading = true;
    try {
      final ok = await send(draft);
      if (ok && !isClosed && state.pending == draft) emit(state.copyWith(clearPending: true));
    } catch (_) {
      // Stays pending; the next launch tries again.
    } finally {
      _uploading = false;
    }
  }

  @override
  void onChange(Change<ReviewState> change) {
    super.onChange(change);
    final s = change.nextState;
    _store.write(_key, {
      'levelsPlayed': s.levelsPlayed,
      'nextPromptAt': s.nextPromptAt,
      'submitted': s.submitted,
      if (s.pending != null) 'pending': s.pending!.toJson(),
    });
  }
}
