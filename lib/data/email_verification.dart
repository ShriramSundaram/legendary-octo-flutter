import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

abstract class VerificationAccount {
  String get email;
  bool get verified;
  Future<void> send();
  Future<bool> refresh();
  Future<void> signOut();
}

class FirebaseVerificationAccount implements VerificationAccount {
  FirebaseVerificationAccount(this.auth, this.uid);
  final FirebaseAuth auth;
  final String uid;
  User get _user {
    final user = auth.currentUser;
    if (user == null || user.uid != uid) {
      throw FirebaseAuthException(code: 'user-token-expired');
    }
    return user;
  }

  @override
  String get email => _user.email ?? '';
  @override
  bool get verified => _user.emailVerified;
  @override
  Future<void> send() => _user.sendEmailVerification();
  @override
  Future<bool> refresh() async {
    await _user.reload();
    return _user.emailVerified;
  }

  @override
  Future<void> signOut() async {
    _user; // Do not sign out a different account after an account switch.
    await auth.signOut();
  }
}

/// No automatic sends or polling. Deadlines survive reopening and app restarts.
class EmailVerificationController extends ChangeNotifier {
  EmailVerificationController({
    required this.account,
    required Map saved,
    required this.persist,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now {
    email = account.email;
    verified = account.verified;
    sendAfter = saved['sendAfter'] is int ? saved['sendAfter'] as int : 0;
    checkAfter = saved['checkAfter'] is int ? saved['checkAfter'] as int : 0;
    blockedUntil =
        saved['blockedUntil'] is int ? saved['blockedUntil'] as int : 0;
    if (_remaining(blockedUntil) > 0) message = _blockedMessage;
  }

  factory EmailVerificationController.current() {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) throw StateError('No signed-in account');
    final box = Hive.box('LocalDatabase');
    final key = 'emailVerificationRateV1:${user.uid}';
    final saved = box.get(key);
    return EmailVerificationController(
        account: FirebaseVerificationAccount(auth, user.uid),
        saved: saved is Map ? saved : {},
        persist: (value) => box.put(key, value));
  }

  final VerificationAccount account;
  late final String email;
  final Future<void> Function(Map<String, int>) persist;
  final DateTime Function() now;
  bool sending = false, checking = false, verified = false, _disposed = false;
  int sendAfter = 0, checkAfter = 0, blockedUntil = 0;
  static const _blockedMessage =
      'Firebase has temporarily limited verification requests. '
      'Use the latest email already in your inbox or spam folder. '
      'We will pause requests for 15 minutes; Firebase may need longer. '
      'Your account has not been deleted.';
  String? message;
  int _remaining(int deadline) =>
      ((deadline - now().millisecondsSinceEpoch) / 1000).ceil().clamp(0, 86400);
  int get sendWait => _remaining(sendAfter);
  int get checkWait => _remaining(checkAfter);
  bool get busy => sending || checking;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _save() => persist({
        'sendAfter': sendAfter,
        'checkAfter': checkAfter,
        'blockedUntil': blockedUntil
      });

  Future<void> _failure(Object error) async {
    final code = error is FirebaseAuthException ? error.code : '';
    if (code == 'too-many-requests') {
      final deadline =
          now().add(const Duration(minutes: 15)).millisecondsSinceEpoch;
      sendAfter = deadline;
      checkAfter = deadline;
      blockedUntil = deadline;
      message = _blockedMessage;
      try {
        await _save();
      } catch (_) {
        // Keep the in-memory backoff even if local storage is unavailable.
      }
    } else if (code == 'network-request-failed') {
      message =
          'Could not connect. Check your internet connection and try again later.';
    } else if (['user-token-expired', 'user-disabled', 'user-not-found']
        .contains(code)) {
      message =
          'Your sign-in session is no longer available. Return to sign in.';
    } else {
      message = 'Could not complete verification. Please try again later.';
    }
  }

  Future<void> send() async {
    if (_disposed || busy || verified || sendWait > 0) return;
    sending = true;
    message = null;
    _notify();
    try {
      // Persist before sending so reopening or a crash cannot bypass cooldown.
      sendAfter = now().add(const Duration(seconds: 60)).millisecondsSinceEpoch;
      await _save();
      if (_disposed) return;
      await account.send();
      message = 'Verification email sent. Check your inbox and spam folder, '
          'open the latest link, then return here.';
    } catch (error) {
      await _failure(error);
    } finally {
      sending = false;
      _notify();
    }
  }

  Future<void> check() async {
    if (_disposed || busy || verified || checkWait > 0) return;
    checking = true;
    _notify();
    try {
      checkAfter =
          now().add(const Duration(seconds: 10)).millisecondsSinceEpoch;
      await _save();
      if (_disposed) return;
      verified = await account.refresh();
      message = verified
          ? null
          : 'Your email is not verified yet. Open the latest verification link, then check again.';
    } catch (error) {
      await _failure(error);
    } finally {
      checking = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
