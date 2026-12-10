import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class PasswordResetController extends ChangeNotifier {
  PasswordResetController(
      {required this.sendEmail,
      required this.saveDeadline,
      int deadline = 0,
      DateTime Function()? now})
      : deadline = deadline,
        now = now ?? DateTime.now;
  factory PasswordResetController.current() {
    final box = Hive.box('LocalDatabase');
    const key = 'passwordResetSendAfterV1';
    final saved = box.get(key);
    return PasswordResetController(
        sendEmail: (email) =>
            FirebaseAuth.instance.sendPasswordResetEmail(email: email),
        saveDeadline: (deadline) => box.put(key, deadline),
        deadline: saved is int ? saved : 0);
  }
  final Future<void> Function(String) sendEmail;
  final Future<void> Function(int) saveDeadline;
  final DateTime Function() now;
  int deadline;
  bool busy = false, _disposed = false;
  String? message;
  int get wait =>
      ((deadline - now().millisecondsSinceEpoch) / 1000).ceil().clamp(0, 86400);
  static const acceptedMessage =
      'If an account exists for this address, Firebase will send a reset link. '
      'Delivery can take a few minutes. Check Spam/Junk and search all folders for '
      'germanreminderapp. This confirmation does not guarantee inbox delivery. '
      'Check the spelling of your email before requesting another link.';
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> request(String address) async {
    if (_disposed || busy || wait > 0) return;
    final email = address.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      message = 'Please enter a valid email address.';
      _notify();
      return;
    }
    busy = true;
    message = null;
    _notify();
    try {
      deadline = now().add(const Duration(seconds: 60)).millisecondsSinceEpoch;
      await saveDeadline(deadline);
      if (_disposed) return;
      await sendEmail(email);
      message = acceptedMessage;
    } catch (error) {
      final code = error is FirebaseAuthException ? error.code : '';
      if (code == 'too-many-requests') {
        deadline =
            now().add(const Duration(minutes: 15)).millisecondsSinceEpoch;
        try {
          await saveDeadline(deadline);
        } catch (_) {}
        message =
            'Firebase has temporarily limited email requests. Requests are paused for 15 minutes; '
            'Firebase may need longer. Check your existing email and Spam/Junk instead of repeatedly retrying.';
      } else if (code == 'user-not-found') {
        message = acceptedMessage;
      } else if (code == 'network-request-failed') {
        message =
            'Could not connect. Check your internet connection and try again later.';
      } else if (code == 'invalid-email' || code == 'missing-email') {
        message = 'Please enter a valid email address.';
      } else {
        message = 'Could not request a reset email. Please try again later.';
      }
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
