import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

import '../contracts/app_info.dart';
import '../logging/app_logger.dart';
import '../state/review_cubit.dart';
import 'leaderboard_service.dart';

/// Stores a player's game review in Firestore (`reviews/{uid}`, one per
/// player). Returns false when Firebase is missing or offline, so the cubit
/// keeps the review and tries again on a later launch.
class ReviewService {
  ReviewService._();

  static const String _collection = 'reviews';
  static const Duration _timeout = Duration(seconds: 10);

  static Future<bool> upload(ReviewDraft draft) async {
    if (!LeaderboardService.isSupported) return false;
    final uid = await LeaderboardService.ensureSignedIn();
    if (uid == null || uid.isEmpty) return false;
    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .set({
            ...draft.toJson(),
            'appVersion': appVersion,
            'platform': 'android',
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(_timeout);
      return true;
    } catch (e) {
      AppLogger.instance.warn('review', LogCodes.reviewUploadFailure, 'review upload failed', {'error': '$e'});
      return false;
    }
  }
}
