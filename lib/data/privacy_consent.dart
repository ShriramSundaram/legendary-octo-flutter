import 'dart:async';
import 'package:flutter/foundation.dart';

const telemetryEvents = {
  'onboarding_complete',
  'review_start',
  'review_complete',
  'mission_start',
  'mission_complete',
  'test_start',
  'test_complete',
  'reminder_open',
  'sync_failure'
};

abstract class TelemetrySink {
  Future<void> consent({required bool usage, required bool diagnostics});
  Future<void> event(String name, Map<String, Object> fields);
  Future<void> diagnostic(String category, StackTrace stack,
      {bool fatal = false});
}

class PrivacyController extends ChangeNotifier {
  PrivacyController(this.sink, this.save);
  final TelemetrySink sink;
  final Future<void> Function(Map<String, bool>) save;
  bool usage = false, diagnostics = false, busy = false;
  Future<void> _tail = Future.value();
  int _generation = 0;
  Future<void> apply(
      {required bool usage, required bool diagnostics, bool persist = true}) {
    final request = ++_generation;
    // Stop Dart events immediately, including while native consent is changing.
    this.usage = false;
    this.diagnostics = false;
    final next = _tail.catchError((Object _) {}).then((_) async {
      if (request != _generation) return;
      busy = true;
      notifyListeners();
      try {
        if (persist) await save({'usage': usage, 'diagnostics': diagnostics});
        if (request != _generation) return;
        await sink.consent(usage: usage, diagnostics: diagnostics);
        if (request == _generation) {
          this.usage = usage;
          this.diagnostics = diagnostics;
        }
      } finally {
        busy = false;
        notifyListeners();
      }
    });
    _tail = next;
    return next;
  }

  Future<void> event(String name, {String? kind, int? count}) async {
    if (!usage || !telemetryEvents.contains(name)) return;
    final fields = <String, Object>{};
    if (kind != null &&
        {'review', 'mission', 'topicTest', 'quickVocabularyCheck'}
            .contains(kind)) fields['kind'] = kind;
    if (count != null && count >= 0 && count <= 100) fields['count'] = count;
    try {
      await sink.event(name, fields);
    } catch (_) {}
  }

  Future<void> report(Object error, StackTrace stack,
      {bool fatal = false}) async {
    if (!diagnostics) return;
    // Never forward exception messages, vocabulary, email addresses or audio.
    final category =
        error.runtimeType.toString().replaceAll(RegExp('[^A-Za-z0-9_]'), '');
    try {
      await sink.diagnostic(
          category.substring(0, category.length.clamp(0, 80)), stack,
          fatal: fatal);
    } catch (_) {}
  }
}
