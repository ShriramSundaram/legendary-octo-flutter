import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/privacy_consent.dart';
import 'package:germanreminder/data/account_deletion.dart';

class FakeTelemetry implements TelemetrySink {
  final events = <String>[], reports = <String>[], consents = <String>[];
  Completer<void>? gate;
  @override
  Future<void> consent({required bool usage, required bool diagnostics}) async {
    consents.add('$usage:$diagnostics');
    if (gate != null) await gate!.future;
  }

  @override
  Future<void> event(String name, Map<String, Object> fields) async {
    events.add('$name:$fields');
  }

  @override
  Future<void> diagnostic(String category, StackTrace stack,
      {bool fatal = false}) async {
    reports.add(category);
  }
}

class FakeDeletion implements AccountDeletionServices {
  @override
  String? currentUid = 'alice';
  final calls = <String>[];
  String? fail;
  bool switchAfterQueue = false,
      switchAfterReminders = false,
      switchAfterClear = false;
  Future<void> call(String name) async {
    calls.add(name);
    if (name == fail) throw StateError('temporary');
  }

  @override
  Future<void> reauthenticate(String password) => call('reauth');
  @override
  Future<void> cancelReminders() async {
    await call('reminders');
    if (switchAfterReminders) currentUid = 'bob';
  }

  @override
  Future<void> requestServerDeletion() async {
    await call('queue');
    if (switchAfterQueue) currentUid = 'bob';
  }

  @override
  Future<void> stopCloudSync() => call('stop');
  @override
  Future<void> clearLocalAccount(String uid) async {
    expect(uid, 'alice');
    await call('clear');
    if (switchAfterClear) currentUid = 'bob';
  }

  @override
  Future<void> signOut() => call('signOut');
}

void main() {
  test('explicit device cleanup never requests server deletion', () async {
    final service = FakeDeletion();
    await clearLocalDeviceData(service, 'alice');
    expect(service.calls, ['reminders', 'stop', 'clear', 'signOut']);
  });
  test('device cleanup rejects foreign accounts and stops after account change',
      () async {
    final foreign = FakeDeletion()..currentUid = 'bob';
    await expectLater(clearLocalDeviceData(foreign, 'alice'), throwsStateError);
    expect(foreign.calls, isEmpty);
    final changed = FakeDeletion()..switchAfterReminders = true;
    await expectLater(clearLocalDeviceData(changed, 'alice'), throwsStateError);
    expect(changed.calls, ['reminders']);
  });
  test('switching after captured local cleanup never signs out another account',
      () async {
    final service = FakeDeletion()..switchAfterClear = true;
    await clearLocalDeviceData(service, 'alice');
    expect(service.calls, ['reminders', 'stop', 'clear']);
    expect(service.currentUid, 'bob');
  });
  test(
      'optional telemetry is off until consent; no raw exception details or arbitrary events',
      () async {
    final sink = FakeTelemetry();
    final c = PrivacyController(sink, (_) async {});
    await c.event('review_start');
    await c.report(StateError('private@email.test'), StackTrace.current);
    expect(sink.events, isEmpty);
    expect(sink.reports, isEmpty);
    await c.apply(usage: true, diagnostics: true);
    await c.event('review_start', kind: 'private@email.test', count: 999999);
    await c.event('private@email.test');
    await c.report(StateError('private@email.test'), StackTrace.current);
    expect(sink.events, ['review_start:{}']);
    expect(sink.reports, ['StateError']);
    await c.apply(usage: false, diagnostics: false);
    await c.event('review_complete');
    expect(sink.events.length, 1);
    c.dispose();
  });
  test('account switch cancels an older pending consent change', () async {
    final sink = FakeTelemetry()..gate = Completer<void>();
    final c = PrivacyController(sink, (_) async {});
    final old = c.apply(usage: true, diagnostics: true, persist: false);
    await Future<void>.delayed(Duration.zero);
    final next = c.apply(usage: false, diagnostics: false, persist: false);
    sink.gate!.complete();
    await old;
    await next;
    expect(c.usage, isFalse);
    expect(c.diagnostics, isFalse);
    expect(sink.consents.last, 'false:false');
    c.dispose();
  });
  test('undeployed deletion backend changes nothing', () async {
    final s = FakeDeletion();
    final c = AccountDeletionController(s, backendReady: false);
    await c.request('password');
    expect(s.calls, isEmpty);
    expect(c.accepted, isFalse);
    expect(c.error, contains('not enabled'));
    c.dispose();
  });
  test('failed server request never clears local data or signs out', () async {
    final s = FakeDeletion()..fail = 'queue';
    final actual = AccountDeletionController(s, backendReady: true);
    await actual.request('password');
    expect(s.calls, ['reauth', 'reminders', 'queue']);
    expect(actual.accepted, isFalse);
    actual.dispose();
  });
  test(
      'accepted deletion clears only captured account; local retry does not reauthenticate disabled user',
      () async {
    final s = FakeDeletion()..fail = 'clear';
    final c = AccountDeletionController(s, backendReady: true);
    await c.request('password');
    expect(c.accepted, isTrue);
    expect(c.completed, isFalse);
    s.fail = null;
    await c.request('');
    expect(c.completed, isTrue);
    expect(s.calls.where((x) => x == 'queue').length, 1);
    expect(s.calls.where((x) => x == 'reauth').length, 1);
    c.dispose();
  });
  test(
      'switching account after server acknowledgement never signs out the new account',
      () async {
    final s = FakeDeletion()..switchAfterQueue = true;
    final c = AccountDeletionController(s, backendReady: true);
    await c.request('password');
    expect(c.completed, isTrue);
    expect(s.calls, isNot(contains('signOut')));
    c.dispose();
  });
}
