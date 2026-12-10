import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/cloud_sync.dart';
import 'package:germanreminder/data/cloud_records.dart';
import 'package:germanreminder/data/learning_progress.dart';

Map<String, dynamic> copy(Map value) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(value)));

class MemoryCloudLocal implements CloudLocal {
  @override
  Map<String, dynamic> values = {};
  @override
  Map<String, dynamic>? ledger;
  @override
  bool current = true;
  bool fail = false;
  @override
  Future<void> commit(
      Map<String, dynamic> changes, Map<String, dynamic> next) async {
    if (fail) throw StateError('disk failure');
    values.addAll(copy(changes));
    ledger = copy(next);
  }
}

class MemoryCloudTransport implements CloudTransport {
  final records = <String, CloudRecord>{};
  bool offline = false;
  int uploads = 0, fetches = 0;
  final cursors = <int?>[];
  Completer<void>? gate;
  @override
  Future<List<CloudRecord>> fetch({int? since}) async {
    fetches++;
    cursors.add(since);
    if (offline) throw StateError('offline');
    return records.values.toList();
  }

  @override
  Future<void> upload(CloudRecord r) async {
    if (offline) throw StateError('offline');
    uploads++;
    if (gate != null) await gate!.future;
    if ((records[r.id]?.revision ?? 0) < r.revision) records[r.id] = r;
  }
}

CloudSyncEngine engine(
        MemoryCloudLocal local, MemoryCloudTransport remote, String writer) =>
    CloudSyncEngine(local, remote, writer: writer * 32);
Map<String, dynamic> review(LearningProgress progress) => {
      'schemaVersion': 1,
      'states': {},
      'session': null,
      'progressV1': progress.toMap()
    };
void main() {
  test('merged answer events reconcile a shared review result', () {
    CloudRecord record(String kind, String key, Map<String, dynamic> data) =>
        CloudRecord(
            kind: kind,
            key: key,
            writer: 'a' * 32,
            revision: 1,
            at: '2026-11-29T00:00:00Z',
            data: data);
    final session = record('reviewSession', 'session', {
      'id': 'session',
      'ids': ['a', 'b'],
      'level': 'A1',
      'position': 2,
      'again': 0,
      'remembered': 2
    });
    final event = record('reviewEvent', 'session:0',
        {'day': '2026-11-29', 'remembered': false, 'sessionComplete': false});
    final legacy = projectCloudData([session, event])['learningReviewV1'];
    expect(legacy['session']['remembered'], 2);
    final projected = projectCloudData([
      session,
      event,
      record('reviewEvent', 'session:1',
          {'day': '2026-11-29', 'remembered': true, 'sessionComplete': true})
    ])['learningReviewV1'];
    expect(projected['session']['remembered'], 1);
    expect(projected['session']['again'], 1);
    expect(projected['sessionsV1']['session']['again'], 1);
  });
  test('cloud payload is frozen before later UI changes', () {
    final ids = ['a', 'b'];
    final payload = {
      'id': 'session',
      'ids': ids,
      'level': 'A1',
      'position': 0,
      'again': 0,
      'remembered': 0
    };
    final record = CloudRecord(
        kind: 'reviewSession',
        key: 'session',
        writer: 'a' * 32,
        revision: 1,
        at: '2026-11-29T00:00:00Z',
        data: payload);
    ids.add('c');
    payload['position'] = 1;
    expect(record.data['ids'], ['a', 'b']);
    expect(record.data['position'], 0);
  });
  test(
      'incremental restore cursor survives restart and never advances after failed commit',
      () async {
    final local = MemoryCloudLocal(), remote = MemoryCloudTransport();
    CloudRecord goal(int version, int timestamp) => CloudRecord(
        kind: 'missionGoal',
        key: 'daily',
        writer: 'a' * 32,
        revision: version,
        serverAt: timestamp,
        at: '2026-11-29T00:00:00Z',
        data: {'goal': version});
    final first = goal(1, 1000000);
    remote.records[first.id] = first;
    var e = engine(local, remote, 'b');
    await e.sync();
    expect(e.lastServerAt, 1000000);
    e.dispose();
    e = engine(local, remote, 'b');
    final newer = goal(2, 2000000);
    remote.records[newer.id] = newer;
    local.fail = true;
    await e.sync();
    expect(remote.cursors.last, 1000000);
    expect(e.lastServerAt, 1000000);
    local.fail = false;
    await e.sync();
    expect(e.lastServerAt, 2000000);
    expect(local.values['missionDailyGoalV1'], 2);
    e.dispose();
  });
  test(
      'all review attempts survive while an explicit pointer selects the active one',
      () {
    CloudRecord session(String id, int revision) => CloudRecord(
            kind: 'reviewSession',
            key: id,
            writer: 'a' * 32,
            revision: revision,
            at: '2026-11-29T00:00:00Z',
            data: {
              'id': id,
              'ids': ['a'],
              'level': 'A1',
              'position': 0,
              'again': 0,
              'remembered': 0
            });
    final pointer = CloudRecord(
        kind: 'reviewPointer',
        key: 'current',
        writer: 'b' * 32,
        revision: 3,
        at: '2026-11-29T00:00:00Z',
        data: {'id': 'first'});
    final restored =
        projectCloudData([session('first', 1), session('second', 2), pointer]);
    expect(restored['learningReviewV1']['sessionsV1'].length, 2);
    expect(restored['learningReviewV1']['session']['id'], 'first');
  });
  test(
      'different pre-event history baselines are not summed or mixed into inflated totals',
      () {
    CloudRecord baseline(String writer, int again, int remembered) =>
        CloudRecord(
            kind: 'legacyDay',
            key: '2026-11-29',
            writer: writer * 32,
            revision: 1,
            at: '2026-11-29T00:00:00Z',
            data: {'again': again, 'remembered': remembered, 'sessions': 1});
    final merged = mergeCloudRecord(baseline('a', 5, 5), baseline('b', 8, 2));
    expect(
        (merged.data['again'] as int) + (merged.data['remembered'] as int), 10);
  });
  test('fresh offline restore never uploads defaults or claims usable/synced',
      () async {
    final local = MemoryCloudLocal(),
        remote = MemoryCloudTransport()..offline = true;
    final e = engine(local, remote, 'a');
    await e.sync();
    expect(e.usable, isFalse);
    expect(remote.uploads, 0);
    expect(local.values, isEmpty);
    expect(e.status, CloudStatus.waiting);
    e.dispose();
  });
  test('legacy progress migrates once and restores on fresh installation',
      () async {
    final local = MemoryCloudLocal(), remote = MemoryCloudTransport();
    final baseline = LearningProgress(days: {
      '2026-11-29': const PracticeDay(again: 2, remembered: 3, sessions: 1)
    }, credited: [
      'old:0',
      'old:1',
      'old:2',
      'old:3',
      'old:4'
    ]);
    local.values['learningReviewV1'] = review(baseline);
    final e = engine(local, remote, 'a');
    await e.sync();
    expect(e.status, CloudStatus.synced);
    final writes = remote.uploads;
    await e.sync();
    expect(remote.uploads, writes);
    final fresh = MemoryCloudLocal(), restored = engine(fresh, remote, 'b');
    await restored.sync();
    final p = LearningProgress.fromMap(
        fresh.values['learningReviewV1']['progressV1']);
    expect(p.on(DateTime(2026, 11, 29)).reviews, 5);
    expect(p.on(DateTime(2026, 11, 29)).sessions, 1);
    expect(restored.pending, 0);
    expect(restored.usable, isTrue);
    await restored.sync();
    expect(remote.uploads, writes);
    e.dispose();
    restored.dispose();
  });
  test('offline answers survive restart and duplicate uploads count once',
      () async {
    final local = MemoryCloudLocal(), remote = MemoryCloudTransport();
    var e = engine(local, remote, 'a');
    await e.sync();
    remote.offline = true;
    final progress = LearningProgress().record(
        id: 'session:0',
        local: DateTime(2026, 11, 29),
        remembered: true,
        sessionComplete: true);
    await e.write('learningReviewV1', review(progress));
    await Future<void>.delayed(Duration.zero);
    expect(e.pending, greaterThan(0));
    e.dispose();
    remote.offline = false;
    e = engine(local, remote, 'a');
    await e.sync();
    await e.sync();
    final fresh = MemoryCloudLocal(), other = engine(fresh, remote, 'b');
    await other.sync();
    final p = LearningProgress.fromMap(
        fresh.values['learningReviewV1']['progressV1']);
    expect(p.on(DateTime(2026, 11, 29)).reviews, 1);
    expect(p.on(DateTime(2026, 11, 29)).sessions, 1);
    e.dispose();
    other.dispose();
  });
  test('two-device independent answer events merge without summing snapshots',
      () async {
    final remote = MemoryCloudTransport(),
        a = MemoryCloudLocal(),
        b = MemoryCloudLocal();
    final one = engine(a, remote, 'a'), two = engine(b, remote, 'b');
    await one.sync();
    await two.sync();
    remote.offline = true;
    final now = DateTime(2026, 11, 29);
    await one.write(
        'learningReviewV1',
        review(LearningProgress().record(
            id: 'a:0', local: now, remembered: true, sessionComplete: true)));
    await two.write(
        'learningReviewV1',
        review(LearningProgress().record(
            id: 'b:0', local: now, remembered: false, sessionComplete: true)));
    await Future<void>.delayed(Duration.zero);
    remote.offline = false;
    await one.sync();
    await two.sync();
    await one.sync();
    final p =
        LearningProgress.fromMap(a.values['learningReviewV1']['progressV1']);
    expect(p.on(now).reviews, 2);
    expect(p.on(now).sessions, 2);
    expect(p.on(now).again, 1);
    expect(p.on(now).remembered, 1);
    await one.sync();
    expect(
        LearningProgress.fromMap(a.values['learningReviewV1']['progressV1'])
            .on(now)
            .reviews,
        2);
    one.dispose();
    two.dispose();
  });
  test('failed local commit rolls back queue and checkpoint', () async {
    final local = MemoryCloudLocal(), remote = MemoryCloudTransport();
    final e = engine(local, remote, 'a');
    await e.sync();
    local.fail = true;
    await expectLater(e.write('missionDailyGoalV1', 2), throwsStateError);
    expect(e.pending, 0);
    expect(e.records, isEmpty);
    expect(local.values, isEmpty);
    e.dispose();
  });
  test('account change while uploading cannot acknowledge another account',
      () async {
    final local = MemoryCloudLocal(), remote = MemoryCloudTransport();
    final e = engine(local, remote, 'a');
    await e.sync();
    remote.offline = true;
    await e.write('missionDailyGoalV1', 2);
    await Future<void>.delayed(Duration.zero);
    remote.offline = false;
    remote.gate = Completer<void>();
    final flushing = e.sync(pull: false);
    await Future<void>.delayed(Duration.zero);
    local.current = false;
    remote.gate!.complete();
    await flushing;
    expect(e.pending, 1);
    expect(e.status, isNot(CloudStatus.synced));
    e.dispose();
  });
  test(
      'a newer edit during an upload is not cleared by the older acknowledgement',
      () async {
    final local = MemoryCloudLocal(), remote = MemoryCloudTransport();
    final e = engine(local, remote, 'a');
    await e.sync();
    remote.offline = true;
    await e.write('missionDailyGoalV1', 2);
    await Future<void>.delayed(Duration.zero);
    remote.offline = false;
    remote.gate = Completer<void>();
    final flushing = e.sync(pull: false);
    await Future<void>.delayed(Duration.zero);
    await e.write('missionDailyGoalV1', 3);
    remote.gate!.complete();
    await flushing;
    expect(e.pending, 0);
    expect(remote.records.values.single.data['goal'], 3);
    e.dispose();
  });
  test('furthest session checkpoint wins over a stale higher Lamport revision',
      () {
    CloudRecord record(int position, int revision, String writer) =>
        CloudRecord(
            kind: 'reviewSession',
            key: 'session',
            writer: writer * 32,
            revision: revision,
            at: '2026-11-29T00:00:00Z',
            data: {
              'id': 'session',
              'ids': ['a', 'b'],
              'level': 'A1',
              'topic': null,
              'practiceOnly': false,
              'position': position,
              'again': 0,
              'remembered': position
            });
    final fresh = record(2, 2, 'a'), stale = record(1, 9, 'b');
    expect(mergeCloudRecord(fresh, stale).data['position'], 2);
    expect(mergeCloudRecord(stale, fresh).data['position'], 2);
  });
}
