import 'dart:async';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'account_store.dart';
import 'privacy_consent.dart';

class FirebaseTelemetrySink implements TelemetrySink {
  @override
  Future<void> consent({required bool usage, required bool diagnostics}) async {
    final analytics = FirebaseAnalytics.instance;
    await analytics.setConsent(
        analyticsStorageConsentGranted: usage,
        adStorageConsentGranted: false,
        adPersonalizationSignalsConsentGranted: false,
        adUserDataConsentGranted: false);
    await analytics.setAnalyticsCollectionEnabled(usage);
    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(diagnostics);
    if (!diagnostics) await FirebaseCrashlytics.instance.deleteUnsentReports();
    if (!usage) await analytics.resetAnalyticsData();
  }

  @override
  Future<void> event(String name, Map<String, Object> fields) =>
      FirebaseAnalytics.instance.logEvent(name: name, parameters: fields);
  @override
  Future<void> diagnostic(String category, StackTrace stack,
          {bool fatal = false}) =>
      FirebaseCrashlytics.instance.recordError(
          StateError('Sanitized diagnostic: $category'), stack,
          fatal: fatal);
}

class PrivacyRuntime {
  static bool enabled = false;
  static String? _uid;
  static late final PrivacyController controller;
  static Future<void> initialize() async {
    enabled = true;
    controller = PrivacyController(FirebaseTelemetrySink(), (value) async {
      final uid = _uid;
      if (uid == null || AccountStore.activeUid != uid)
        throw StateError('Account changed');
      await Hive.box('LocalDatabase').put(
          AccountStore(Hive.box('LocalDatabase'), uid).key('privacyConsentV1'),
          value);
    });
    await controller.apply(usage: false, diagnostics: false, persist: false);
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      unawaited(controller.report(
          details.exception, details.stack ?? StackTrace.current,
          fatal: true));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(controller.report(error, stack, fatal: true));
      return false;
    };
  }

  static Future<void> bind(String? uid) async {
    if (!enabled) return;
    _uid = uid;
    final value = uid == null
        ? null
        : Hive.box('LocalDatabase').get(
            AccountStore(Hive.box('LocalDatabase'), uid)
                .key('privacyConsentV1'));
    await controller.apply(
        usage: value is Map && value['usage'] == true,
        diagnostics: value is Map && value['diagnostics'] == true,
        persist: false);
  }

  static void event(String name, {String? kind, int? count}) {
    if (enabled) unawaited(controller.event(name, kind: kind, count: count));
  }
}
