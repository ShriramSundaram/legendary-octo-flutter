import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import 'account_store.dart';
import 'cloud_sync.dart';
import 'firestore_cloud.dart';
import 'privacy_runtime.dart';

bool isCloudLearningKey(String key) =>
    const {
      'learningReviewV1',
      'learningActivitiesV1',
      'missionSessionsV1',
      'practiceSessionsV1',
      'testCheckpointsV1',
      'missionDailyGoalV1',
      'CurrentLevel',
      'UserName'
    }.contains(key) ||
    key.startsWith('missionLatestV1:');

class HiveCloudLocal implements CloudLocal {
  HiveCloudLocal(this.account);
  final AccountStore account;
  @override
  bool get current => AccountStore.activeUid == account.uid;
  @override
  Map<String, dynamic> get values {
    final prefix = account.key('');
    return {
      for (final key in account.box.keys.whereType<String>())
        if (key.startsWith(prefix) &&
            isCloudLearningKey(key.substring(prefix.length)))
          key.substring(prefix.length): account.box.get(key)
    };
  }

  @override
  Map<String, dynamic>? get ledger {
    final value = account.box.get(account.key('cloudLedgerV1'));
    return value == null ? null : Map<String, dynamic>.from(value as Map);
  }

  @override
  Future<void> commit(
      Map<String, dynamic> values, Map<String, dynamic> ledger) async {
    if (!current) throw StateError('Account changed');
    await account.box.putAll({
      for (final e in values.entries) account.key(e.key): e.value,
      account.key('cloudLedgerV1'): ledger
    });
    if (!current) throw StateError('Account changed');
  }
}

class LearningCloudRuntime {
  static bool enabled = false;
  static final active = ValueNotifier<CloudSyncEngine?>(null);
  static final problem = ValueNotifier<String?>(null);
  static Future<void> Function(String uid)? onDeletionDetected;
  static String? uid;
  static Timer? _retry;
  static void install() {
    if (enabled) return;
    WidgetsBinding.instance.addObserver(_CloudLifecycle());
    enabled = true;
    AccountStore.cloudWrite = (account, name, value) {
      if (!isCloudLearningKey(name))
        return account.box.put(account.key(name), value);
      final engine = active.value;
      if (account.uid != uid || engine == null)
        throw StateError('Cloud account not ready');
      return engine.write(name, value);
    };
  }

  static Future<void> bind(String? next) async {
    if (next == uid && (next == null || active.value != null)) return;
    _retry?.cancel();
    final old = active.value;
    active.value = null;
    old?.dispose();
    uid = next;
    problem.value = null;
    if (next == null) return;
    final account = AccountStore(Hive.box('LocalDatabase'), next);
    late final CloudSyncEngine engine;
    try {
      engine = CloudSyncEngine(
          HiveCloudLocal(account),
          FirestoreCloudTransport(FirebaseFirestore.instance, next,
              () => uid == next && AccountStore.activeUid == next));
    } catch (_) {
      problem.value =
          'Could not open saved learning data. It has not been reset. Please retry.';
      return;
    }
    var deletionHandled = false;
    var failureReported = false;
    engine.addListener(() {
      final failed = engine.status == CloudStatus.failed ||
          engine.status == CloudStatus.waiting;
      if (failed && !failureReported) PrivacyRuntime.event('sync_failure');
      failureReported = failed;
      if (!deletionHandled && engine.errorCode == 'account-deletion-pending') {
        deletionHandled = true;
        final handler = onDeletionDetected;
        if (handler != null) unawaited(handler(next).catchError((Object _) {}));
      }
    });
    active.value = engine;
    var failures = 0;
    var retryAfter = DateTime.now();
    _retry = Timer.periodic(const Duration(seconds: 15), (_) async {
      if (uid != next ||
          DateTime.now().isBefore(retryAfter) ||
          (engine.restored && engine.pending == 0)) return;
      await engine.sync(pull: false);
      failures =
          engine.status == CloudStatus.synced ? 0 : (failures + 1).clamp(0, 5);
      retryAfter = DateTime.now().add(Duration(seconds: 15 * (1 << failures)));
    });
    await engine.sync();
  }
}

// Recovery pulls must still happen on app resume when sync controls live only
// in Profile, which may never have been opened on this installation.
class _CloudLifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
      unawaited(LearningCloudRuntime.active.value?.sync() ?? Future.value());
  }
}
