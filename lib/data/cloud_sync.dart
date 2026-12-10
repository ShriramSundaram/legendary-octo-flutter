import 'dart:async';
import 'package:flutter/foundation.dart';
import 'cloud_records.dart';
import 'learning_progress.dart';

abstract class CloudTransport {
  Future<List<CloudRecord>> fetch({int? since});
  Future<void> upload(CloudRecord record);
}

abstract class CloudLocal {
  Map<String, dynamic> get values;
  Map<String, dynamic>? get ledger;
  Future<void> commit(Map<String, dynamic> values, Map<String, dynamic> ledger);
  bool get current;
}

enum CloudStatus { restoring, saving, synced, waiting, failed, signedOut }

class AccountDeletionPending implements Exception {}

/// Network calls are outside the local write lock. Local value+outbox share a
/// Hive write, and only an acknowledged server transaction clears an operation.
class CloudSyncEngine extends ChangeNotifier {
  CloudSyncEngine(this.local, this.remote, {String? writer}) {
    final saved = local.ledger ?? {};
    this.writer = saved['writer'] as String? ?? writer ?? newReviewSessionId();
    clock = saved['clock'] as int? ?? 0;
    restored = saved['restored'] == true;
    lastServerAt = saved['lastServerAt'] as int?;
    for (final raw in (saved['records'] as Map? ?? {}).values) {
      final r = CloudRecord.fromMap(raw);
      records[r.logicalId] = r;
    }
    for (final raw in (saved['outbox'] as Map? ?? {}).values) {
      final r = CloudRecord.fromMap(raw);
      outbox[r.id] = r;
    }
    hasLocalData = local.values.keys
        .any((key) => extractCloudData(key, local.values[key]).isNotEmpty);
  }
  final CloudLocal local;
  final CloudTransport remote;
  late final String writer;
  final records = <String, CloudRecord>{}, outbox = <String, CloudRecord>{};
  int clock = 0;
  int? lastServerAt;
  bool restored = false,
      hasLocalData = false,
      _disposed = false,
      _syncing = false;
  CloudStatus status = CloudStatus.restoring;
  String? errorCode;
  Future<void> _tail = Future.value();
  bool get usable => restored || hasLocalData;
  bool get active => !_disposed && local.current;
  int get pending => outbox.length;
  Map<String, dynamic> _ledger() => {
        'schemaVersion': 1,
        'writer': writer,
        'clock': clock,
        'restored': restored,
        'lastServerAt': lastServerAt,
        'records': {
          for (final r in records.values) r.logicalId: r.toMap(local: true)
        },
        'outbox': {for (final r in outbox.values) r.id: r.toMap()}
      };
  Future<T> _lock<T>(Future<T> Function() action) async {
    final prior = _tail;
    final gate = Completer<void>();
    _tail = gate.future;
    await prior;
    final savedRecords = Map<String, CloudRecord>.from(records);
    final savedOutbox = Map<String, CloudRecord>.from(outbox);
    final savedClock = clock, savedRestored = restored;
    final savedServerAt = lastServerAt;
    try {
      if (!active) throw StateError('Account changed');
      return await action();
    } catch (_) {
      records
        ..clear()
        ..addAll(savedRecords);
      outbox
        ..clear()
        ..addAll(savedOutbox);
      clock = savedClock;
      restored = savedRestored;
      lastServerAt = savedServerAt;
      rethrow;
    } finally {
      gate.complete();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _capture(String name, dynamic value) {
    for (final e in extractCloudData(name, value).entries) {
      final split = e.key.indexOf('|'),
          kind = e.key.substring(0, split),
          key = e.key.substring(split + 1);
      final old = records[e.key];
      if (old != null && canonicalJson(old.data) == canonicalJson(e.value))
        continue;
      final next = CloudRecord(
          kind: kind,
          key: key,
          writer: writer,
          revision: ++clock,
          data: e.value,
          at: DateTime.now().toUtc().toIso8601String());
      records[e.key] = old == null ? next : mergeCloudRecord(old, next);
      if (kind != 'learningAttempt' || identical(records[e.key], next))
        outbox[next.id] = next;
    }
    if (records.length > 20000 || outbox.length > 20000)
      throw StateError('Cloud checkpoint capacity reached');
  }

  Future<void> write(String name, dynamic value) async {
    await _lock(() async {
      final migrating = records.isEmpty;
      // Import the prior snapshot before replacing a local key on upgrade.
      if (migrating)
        for (final e in local.values.entries) {
          if (e.key != name) _capture(e.key, e.value);
        }
      _capture(name, value);
      final projected = projectCloudData(records.values);
      final changes = migrating
          ? projected
          : <String, dynamic>{
              if (projected.containsKey(name)) name: projected[name],
              if (name.startsWith('missionLatestV1:') &&
                  projected.containsKey('missionSessionsV1'))
                'missionSessionsV1': projected['missionSessionsV1']
            };
      changes.putIfAbsent(name, () => value);
      await local.commit(changes, _ledger());
      hasLocalData = true;
      status = CloudStatus.saving;
    });
    _notify();
    unawaited(sync(pull: false));
  }

  Future<void> sync({bool pull = true}) async {
    if (!active || _syncing) return;
    _syncing = true;
    try {
      if (!restored || pull) {
        status = CloudStatus.restoring;
        _notify();
        // A server-only read is mandatory before first upload/default creation.
        final incoming = await remote
            .fetch(since: restored ? lastServerAt : null)
            .timeout(const Duration(seconds: 20));
        if (!active) return;
        await _lock(() async {
          for (final e in local.values.entries) _capture(e.key, e.value);
          for (final r in incoming) {
            if (r.serverAt != null &&
                (lastServerAt == null || r.serverAt! > lastServerAt!))
              lastServerAt = r.serverAt;
            clock = clock > r.revision ? clock : r.revision;
            final old = records[r.logicalId];
            records[r.logicalId] = old == null ? r : mergeCloudRecord(old, r);
          }
          if (records.length > 20000)
            throw StateError('Cloud checkpoint capacity reached');
          restored = true;
          await local.commit(projectCloudData(records.values), _ledger());
        });
        _notify();
      }
      if (!restored) return;
      status = CloudStatus.saving;
      _notify();
      while (active && outbox.isNotEmpty) {
        final operation = outbox.values.first;
        await remote.upload(operation).timeout(const Duration(seconds: 20));
        if (!active) return;
        await _lock(() async {
          if (outbox[operation.id]?.revision == operation.revision)
            outbox.remove(operation.id);
          await local.commit({}, _ledger());
        });
      }
      if (active) {
        status = CloudStatus.synced;
        errorCode = null;
        _notify();
      }
    } catch (error) {
      if (active) {
        status = error is AccountDeletionPending || error is FormatException
            ? CloudStatus.failed
            : CloudStatus.waiting;
        errorCode = error is AccountDeletionPending
            ? 'account-deletion-pending'
            : error.runtimeType.toString();
        _notify();
      }
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    status = CloudStatus.signedOut;
    super.dispose();
  }
}
