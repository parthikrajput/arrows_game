import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:games_services/games_services.dart' as gs;
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

import '../logging/app_logger.dart';
import 'firebase_services.dart';

/// A save kept in Firestore `users/{uid}`: the synced save sections plus a
/// short summary the conflict dialog shows.
class CloudSave {
  const CloudSave({required this.sections, this.highestCleared = 0, this.totalStars = 0, this.coins = 0, this.savedAt});

  /// Save section name → that section's JSON (as [SaveStore.read] returns it).
  final Map<String, Map<String, dynamic>> sections;
  final int highestCleared;
  final int totalStars;
  final int coins;
  final DateTime? savedAt;

  static const schemaVersion = 1;

  /// Firestore document body. Sections travel as JSON strings so the save
  /// comes back exactly as it was written (no Firestore type changes).
  Map<String, Object?> toDoc() => {
    'schemaVersion': schemaVersion,
    'highestCleared': highestCleared,
    'totalStars': totalStars,
    'coins': coins,
    'sections': {for (final e in sections.entries) e.key: jsonEncode(e.value)},
  };

  static CloudSave? fromDoc(Map<String, dynamic>? d) {
    if (d == null) return null;
    final raw = d['sections'];
    if (raw is! Map) return null;
    final sections = <String, Map<String, dynamic>>{};
    for (final e in raw.entries) {
      try {
        sections['${e.key}'] = jsonDecode(e.value as String) as Map<String, dynamic>;
      } catch (_) {
        // One broken section must not block the rest of the restore.
      }
    }
    final ts = d['updatedAt'];
    return CloudSave(
      sections: sections,
      highestCleared: (d['highestCleared'] as num?)?.toInt() ?? 0,
      totalStars: (d['totalStars'] as num?)?.toInt() ?? 0,
      coins: (d['coins'] as num?)?.toInt() ?? 0,
      savedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

enum LinkOutcome {
  /// This account is linked to Play Games and holds the device save.
  linked,

  /// The Play Games account already had a cloud save: the player picks one.
  conflict,

  /// Player closed the Play Games sheet, or (silent) was not signed in.
  cancelled,

  /// Network or Firebase error.
  failed,
}

class LinkResult {
  const LinkResult(this.outcome, [this.cloud]);
  final LinkOutcome outcome;

  /// Set with [LinkOutcome.conflict].
  final CloudSave? cloud;
}

/// Firebase Auth (Play Games) and the Firestore cloud save.
abstract class CloudBackend {
  /// Firebase is up and this build has the Play Games ids.
  bool get available;

  /// The Firebase user is signed in with Play Games.
  bool get linked;

  /// Signs in to Play Games and links it to the Firebase user. [silent]
  /// never shows the Play Games sheet (launch-time attempt).
  Future<LinkResult> link({required bool silent});

  Future<bool> save(CloudSave save);
}

/// Builds without Firebase or Play Games ids, and tests.
class NoCloudBackend implements CloudBackend {
  @override
  bool get available => false;
  @override
  bool get linked => false;
  @override
  Future<LinkResult> link({required bool silent}) async => const LinkResult(LinkOutcome.cancelled);
  @override
  Future<bool> save(CloudSave save) async => false;
}

/// Play Games Services v2 → Firebase Auth (`playgames.google.com`), save in
/// Firestore `users/{uid}`. The anonymous account the online Ranks use is
/// upgraded in place when possible, so its uid and Ranks entry stay.
class FirebaseCloudBackend implements CloudBackend {
  /// OAuth "Web client" id of the Firebase project (the one Play Games
  /// Services is linked to). Not a secret; `--dart-define=PGS_WEB_CLIENT_ID=`
  /// (empty) builds without Play Games sign-in.
  static const webClientId = String.fromEnvironment(
    'PGS_WEB_CLIENT_ID',
    defaultValue: '948952629451-ek8ldi3ou6dc9qbddm1m5eqn3lmakt99.apps.googleusercontent.com',
  );

  static const _providerId = 'playgames.google.com';
  static const _users = 'users';
  static const _timeout = Duration(seconds: 15);

  @override
  bool get available =>
      FirebaseServices.ready && webClientId.isNotEmpty && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  FirebaseAuth get _auth => FirebaseAuth.instance;

  static bool _isLinked(User? u) => u != null && u.providerData.any((p) => p.providerId == _providerId);

  @override
  bool get linked => available && _isLinked(_auth.currentUser);

  /// Play Games server auth code, or null when the player is not signed in.
  /// Asking for the code is itself the "signed in?" check: it fails at once
  /// when Play Games has no player and never shows any UI. (The plugin's
  /// player stream would first load the player's picture, which can be slow.)
  Future<String?> _authCode({required bool silent, bool refresh = false}) async {
    Future<String?> ask() async {
      try {
        return await gs.GameAuth.getAuthCode(webClientId, forceRefreshToken: refresh).timeout(_timeout);
      } catch (_) {
        return null;
      }
    }

    final code = await ask();
    if (code != null || silent) return code;
    await gs.GameAuth.signIn(ignoreImages: true);
    return ask();
  }

  @override
  Future<LinkResult> link({required bool silent}) async {
    if (!available) return const LinkResult(LinkOutcome.cancelled);
    try {
      if (_isLinked(_auth.currentUser)) return const LinkResult(LinkOutcome.linked);
      final code = await _authCode(silent: silent);
      if (code == null) return const LinkResult(LinkOutcome.cancelled);
      final user = _auth.currentUser;
      if (user == null) {
        // Fresh install: sign straight in with Play Games.
        await _auth.signInWithCredential(PlayGamesAuthProvider.credential(serverAuthCode: code)).timeout(_timeout);
        return await _afterSwitch();
      }
      try {
        await user.linkWithCredential(PlayGamesAuthProvider.credential(serverAuthCode: code)).timeout(_timeout);
        return const LinkResult(LinkOutcome.linked);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'provider-already-linked') return const LinkResult(LinkOutcome.linked);
        if (e.code != 'credential-already-in-use') rethrow;
      }
      // This Play Games account already belongs to another Firebase user
      // (played before, or on another device). Move to it; the anonymous
      // user's Ranks entry goes so the player isn't listed twice. A server
      // code works once, so ask Play Games for a fresh one.
      final fresh = await _authCode(silent: true, refresh: true);
      if (fresh == null) return const LinkResult(LinkOutcome.failed);
      try {
        await FirebaseFirestore.instance.collection('leaderboard').doc(user.uid).delete().timeout(_timeout);
      } catch (_) {}
      await _auth.signInWithCredential(PlayGamesAuthProvider.credential(serverAuthCode: fresh)).timeout(_timeout);
      return await _afterSwitch();
    } catch (e) {
      AppLogger.instance.warn('account', LogCodes.cloudLinkFailure, 'play games link failed', {'error': '$e'});
      return const LinkResult(LinkOutcome.failed);
    }
  }

  /// Signed in as the Play Games user: a cloud save there means the player
  /// must choose; none means the device save simply goes up.
  Future<LinkResult> _afterSwitch() async {
    final cloud = await _load();
    return cloud == null ? const LinkResult(LinkOutcome.linked) : LinkResult(LinkOutcome.conflict, cloud);
  }

  Future<CloudSave?> _load() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final snap = await FirebaseFirestore.instance.collection(_users).doc(uid).get().timeout(_timeout);
    return CloudSave.fromDoc(snap.data());
  }

  @override
  Future<bool> save(CloudSave save) async {
    final uid = linked ? _auth.currentUser?.uid : null;
    if (uid == null) return false;
    try {
      await FirebaseFirestore.instance
          .collection(_users)
          .doc(uid)
          .set({...save.toDoc(), 'updatedAt': FieldValue.serverTimestamp()})
          .timeout(_timeout);
      return true;
    } catch (e) {
      AppLogger.instance.warn('account', LogCodes.cloudSaveFailure, 'cloud save upload failed', {'error': '$e'});
      return false;
    }
  }
}
