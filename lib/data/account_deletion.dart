import 'package:flutter/foundation.dart';

abstract class AccountDeletionServices {
  String? get currentUid;
  Future<void> reauthenticate(String password);
  Future<void> cancelReminders();
  Future<void> requestServerDeletion();
  Future<void> stopCloudSync();
  Future<void> clearLocalAccount(String uid);
  Future<void> signOut();
}

/// Explicit device-only removal. This never queues or deletes a cloud account.
Future<void> clearLocalDeviceData(
    AccountDeletionServices service, String uid) async {
  if (service.currentUid != uid) throw StateError('Account changed');
  await service.cancelReminders();
  if (service.currentUid != uid) throw StateError('Account changed');
  await service.stopCloudSync();
  await service.clearLocalAccount(uid);
  if (service.currentUid == uid) await service.signOut();
}

class AccountDeletionController extends ChangeNotifier {
  AccountDeletionController(this.service, {required this.backendReady});
  final AccountDeletionServices service;
  final bool backendReady;
  bool busy = false, accepted = false, completed = false, _disposed = false;
  String? deletionUid;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String? error;
  Future<void> request(String password) async {
    if (_disposed || busy || completed) return;
    if (!backendReady) {
      error =
          'Account deletion is not enabled in this build. Your account and saved data are unchanged.';
      _notify();
      return;
    }
    final uid = deletionUid ?? service.currentUid;
    if (uid == null || (!accepted && password.isEmpty)) {
      error = 'Enter your password to confirm account deletion.';
      _notify();
      return;
    }
    busy = true;
    error = null;
    _notify();
    try {
      if (!accepted) {
        await service.reauthenticate(password);
        if (service.currentUid != uid) throw StateError('Account changed');
        try {
          await service.cancelReminders();
        } catch (_) {}
        await service.requestServerDeletion();
        accepted = true;
        deletionUid = uid;
      }
      await service.stopCloudSync();
      await service.clearLocalAccount(uid);
      if (service.currentUid == uid) await service.signOut();
      completed = true;
    } catch (_) {
      error = accepted
          ? 'Deletion is queued on the server, but local cleanup needs retry. Please keep the app installed.'
          : 'Could not request account deletion. Check your connection and password, then retry. Your saved data has not been erased.';
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
