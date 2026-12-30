import 'dart:async';
import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart' show LogCodes;

import '../data/save_store.dart';
import '../logging/app_logger.dart';
import 'analytics.dart';
import 'remote_config.dart';

/// Firebase Analytics, Crashlytics and Remote Config.
///
/// Everything here is optional: without the Firebase config files
/// (google-services.json / GoogleService-Info.plist) or offline, [start]
/// fails quietly and the game runs with launch defaults and local logs.
class FirebaseServices {
  FirebaseServices._();

  static bool _ready = false;
  static bool get ready => _ready;

  static final _startDone = Completer<void>();

  /// Completes when [start] has finished, whether or not Firebase came up.
  static Future<void> get whenStarted => _startDone.future;

  static const _rcCacheKey = 'remoteConfig';

  /// Before the first frame: applies the Remote Config values fetched on the
  /// previous launch. Reads only the local save, so it costs no startup time.
  static void applyCachedConfig(SaveStore store) {
    final cached = store.read(_rcCacheKey);
    if (cached != null) RemoteValues.apply(cached.cast<String, Object?>());
  }

  /// After the first frame. Diagnostics off ⇒ no crash or analytics upload.
  static Future<void> start({
    required SaveStore store,
    required Analytics analytics,
    required bool diagnostics,
    required bool analyticsOn,
  }) async {
    try {
      await _start(store: store, analytics: analytics, diagnostics: diagnostics, analyticsOn: analyticsOn);
    } finally {
      if (!_startDone.isCompleted) _startDone.complete();
    }
  }

  static Future<void> _start({
    required SaveStore store,
    required Analytics analytics,
    required bool diagnostics,
    required bool analyticsOn,
  }) async {
    if (!_supported) return;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      AppLogger.instance.info('config', 'I-FB-OFF', 'Firebase not configured; running without it', {'error': '$e'});
      return;
    }
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
      );
    } catch (e) {
      AppLogger.instance.warn('config', LogCodes.appCheckFailure, 'app check not activated', {'error': '$e'});
    }
    _ready = true;
    await setConsent(diagnostics: diagnostics, analytics: analyticsOn);
    analytics.backend = FirebaseAnalyticsBackend();
    AppLogger.instance.attachSink(CrashlyticsSink());
    unawaited(_fetchConfig(store));
  }

  /// Token that proves a server call comes from the real app, or null.
  /// Purchases can arrive before Firebase is up, so this waits for [start].
  static Future<String?> appCheckToken() async {
    try {
      await _startDone.future.timeout(const Duration(seconds: 15));
      if (!_ready) return null;
      return await FirebaseAppCheck.instance.getToken().timeout(const Duration(seconds: 15));
    } catch (e) {
      AppLogger.instance.warn('config', LogCodes.appCheckFailure, 'no app check token', {'error': '$e'});
      return null;
    }
  }

  /// Crashlytics follows "Share diagnostics"; Analytics also waits for the
  /// age gate. Both stay off in the native config until this runs.
  static Future<void> setConsent({required bool diagnostics, required bool analytics}) async {
    if (!_ready) return;
    try {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(diagnostics && !kDebugMode);
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(analytics);
    } catch (_) {}
  }

  /// Fetched values are stored for the next launch, never applied mid-session.
  static Future<void> _fetchConfig(SaveStore store) async {
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 12),
        ),
      );
      await rc.setDefaults({
        for (final e in RemoteValues.defaults.entries) e.key: e.value is List ? jsonEncode(e.value) : e.value,
      });
      await rc.fetchAndActivate();
      final values = <String, Object?>{
        for (final e in rc.getAll().entries)
          if (e.value.source == ValueSource.valueRemote) e.key: e.value.asString(),
      };
      store.write(_rcCacheKey, values);
      AppLogger.instance.info('config', 'I-RC-FETCH', 'remote config stored for next launch', {'keys': values.length});
    } catch (e) {
      AppLogger.instance.warn('config', LogCodes.remoteConfigFetchFailure, 'remote config fetch failed', {'error': '$e'});
    }
  }

  /// Sends a "Report a problem" to Crashlytics under its Report ID.
  static Future<bool> sendReport(String reportId, String body) async {
    if (!_ready) return false;
    try {
      final c = FirebaseCrashlytics.instance;
      if (!c.isCrashlyticsCollectionEnabled) return false;
      await c.setCustomKey('report_id', reportId);
      for (final line in body.split('\n').take(200)) {
        await c.log(line);
      }
      await c.recordError(PlayerReport(reportId), StackTrace.current, reason: 'player report', fatal: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool get _supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
}

/// Shows up in Crashlytics as a non-fatal issue named after the report.
class PlayerReport implements Exception {
  PlayerReport(this.id);
  final String id;
  @override
  String toString() => 'PlayerReport $id';
}

class FirebaseAnalyticsBackend implements AnalyticsBackend {
  @override
  void logEvent(String name, Map<String, Object> params) {
    final fa = FirebaseAnalytics.instance;
    // GA4 revenue reports read Firebase's own purchase event.
    final Future<void> sent;
    try {
      sent = switch (name) {
        'purchase' => fa.logPurchase(
          currency: params['currency'] as String?,
          value: (params['value'] as num?)?.toDouble(),
          transactionId: params['transaction_id'] as String?,
          items: [AnalyticsEventItem(itemId: params['product'] as String?, itemName: params['product'] as String?)],
          parameters: _rest(params, const {'currency', 'value', 'transaction_id'}),
        ),
        _ => fa.logEvent(name: name, parameters: params),
      };
    } catch (_) {
      return; // value without currency or a reserved name: never crash the game
    }
    unawaited(sent.catchError((_) {}));
  }

  static Map<String, Object> _rest(Map<String, Object> p, Set<String> drop) => {
    for (final e in p.entries)
      if (!drop.contains(e.key)) e.key: e.value,
  };

  @override
  void setUserProperty(String name, String? value) {
    unawaited(FirebaseAnalytics.instance.setUserProperty(name: name, value: value).catchError((_) {}));
  }

  @override
  void setChildDirected(bool on) {
    unawaited(
      FirebaseAnalytics.instance
          .setConsent(adPersonalizationSignalsConsentGranted: !on, adUserDataConsentGranted: !on)
          .catchError((_) {}),
    );
  }
}

/// Warnings become breadcrumbs; errors are non-fatal issues; fatal entries
/// are fatal issues. The last breadcrumbs travel with every issue.
class CrashlyticsSink implements LogSink {
  @override
  void write(LogEntry e) {
    if (e.level.index < LogLevel.info.index) return;
    final c = FirebaseCrashlytics.instance;
    unawaited(c.log('[${e.level.name}][${e.code}] ${e.message}').catchError((_) {}));
    if (e.level.index >= LogLevel.error.index) {
      final stack = e.data?['stack'];
      unawaited(
        c
            .recordError(
              '${e.code}: ${e.message}',
              stack is String ? StackTrace.fromString(stack) : null,
              reason: e.category,
              information: [if (e.data != null) jsonEncode(e.data, toEncodable: (o) => '$o')],
              fatal: e.level == LogLevel.fatal,
            )
            .catchError((_) {}),
      );
    }
  }

  @override
  Future<void> flush() async {}
}
