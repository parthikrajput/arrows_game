import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';
import '../models/leaderboard_entry.dart';
import 'firebase_services.dart';

/// Result of fetching the global Top 50 leaderboard and current user's rank.
class LeaderboardFetchResult {
  const LeaderboardFetchResult({
    required this.top50,
    this.userRank,
  });

  final List<LeaderboardEntry> top50;
  final int? userRank;
}

/// Global Firestore Leaderboard service (`leaderboard/{uid}`).
///
/// All calls are guarded so offline play, unconfigured Firebase builds, and
/// widget/unit tests continue working without throwing.
class LeaderboardService {
  LeaderboardService._();

  static const String _collection = 'leaderboard';
  static const Duration _timeout = Duration(seconds: 10);

  /// True when Firebase has initialized successfully on this launch.
  static bool get isSupported => FirebaseServices.ready;

  /// Currently authenticated Firebase user's UID, or null.
  static String? get currentUid {
    if (!isSupported) return null;
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  /// Ensures a Firebase Auth session exists (using anonymous auth if needed).
  static Future<String?> ensureSignedIn() async {
    if (!isSupported) return null;
    final existing = currentUid;
    if (existing != null) return existing;
    try {
      final cred = await FirebaseAuth.instance.signInAnonymously().timeout(_timeout);
      return cred.user?.uid;
    } catch (e) {
      AppLogger.instance.warn('leaderboard', 'W-LB-AUTH', 'anonymous sign-in failed', {'error': '$e'});
      return null;
    }
  }

  /// Firestore field name used to sort a given [tab].
  static String sortField(LeaderboardTab tab) => switch (tab) {
    LeaderboardTab.highestLevel => 'highestLevel',
    LeaderboardTab.totalStars => 'totalStars',
    LeaderboardTab.streakDays => 'streakDays',
  };

  /// Resolves the 1-based rank of [uid] inside [top50], or null if outside.
  static int? findRankInTop50(List<LeaderboardEntry> top50, String? uid) {
    if (uid == null || uid.isEmpty) return null;
    final idx = top50.indexWhere((e) => e.isCurrentUser || e.uid == uid);
    return idx >= 0 ? idx + 1 : null;
  }

  /// Writes or updates `leaderboard/{uid}` for the current user.
  static Future<bool> syncEntry({
    required String playerName,
    required String snakeColor,
    required int highestLevel,
    required int totalStars,
    required int streakDays,
  }) async {
    if (!isSupported) return false;
    if (highestLevel <= 0 && totalStars <= 0 && streakDays <= 0) return false;

    final uid = await ensureSignedIn();
    if (uid == null || uid.isEmpty) return false;

    try {
      final entry = LeaderboardEntry(
        uid: uid,
        playerName: playerName,
        snakeColor: snakeColor,
        highestLevel: highestLevel,
        totalStars: totalStars,
        streakDays: streakDays,
        isCurrentUser: true,
      );
      final payload = entry.toJson()..['updatedAt'] = FieldValue.serverTimestamp();
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .set(payload, SetOptions(merge: true))
          .timeout(_timeout);
      return true;
    } catch (e) {
      debugPrint('[LeaderboardService] syncEntry error: $e');
      return false;
    }
  }

  /// Fetches Top 50 entries for [tab] and computes the current user's 1-based rank.
  /// Throws on network/Firestore failure so the UI can show a Retry state.
  static Future<LeaderboardFetchResult> fetchLeaderboard(
    LeaderboardTab tab, {
    required int myValue,
  }) async {
    final uid = await ensureSignedIn();
    if (uid == null) {
      throw StateError('Not signed in to Firebase Auth');
    }

    final field = sortField(tab);
    final firestore = FirebaseFirestore.instance;
    final snap = await firestore
        .collection(_collection)
        .orderBy(field, descending: true)
        .limit(50)
        .get()
        .timeout(_timeout);

    final top50 = <LeaderboardEntry>[
      for (final doc in snap.docs)
        LeaderboardEntry.fromJson(
          doc.id,
          doc.data(),
          isCurrentUser: doc.id == uid,
        ),
    ];

    var rank = findRankInTop50(top50, uid);
    if (rank == null && myValue > 0) {
      final countSnap = await firestore
          .collection(_collection)
          .where(field, isGreaterThan: myValue)
          .count()
          .get()
          .timeout(_timeout);
      rank = (countSnap.count ?? 0) + 1;
    }

    return LeaderboardFetchResult(top50: top50, userRank: rank);
  }
}
