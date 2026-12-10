import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

String? signupInputError(String email, String password, String confirmation) {
  if (email.trim().isEmpty) return 'Please enter your email address.';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim())) {
    return 'Please enter a valid email address.';
  }
  if (password.trim().isEmpty) return 'Please enter a password.';
  if (password.trim().length < 6)
    return 'Use at least 6 characters for your password.';
  if (confirmation.trim().isEmpty) return 'Please confirm your password.';
  if (password.trim() != confirmation.trim()) return 'Passwords do not match.';
  return null;
}

String signupErrorMessage(Object error) {
  final code = error is FirebaseAuthException
      ? error.code
      : error is PlatformException
          ? error.code
          : '';
  switch (code) {
    case 'missing-email':
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'missing-password':
      return 'Please enter a password.';
    case 'weak-password':
      return 'Choose a stronger password with more characters, letters and numbers.';
    case 'email-already-in-use':
      return 'This email already has an account. Try signing in or resetting your password.';
    case 'too-many-requests':
      return 'Firebase has temporarily limited sign-up requests. Please wait before trying again.';
    case 'network-request-failed':
      return 'Could not connect. Check your internet connection and try again.';
    case 'channel-error':
      return 'Could not connect to the sign-up service. Close and reopen the app, then try again. If you may have already registered, try signing in.';
    case 'operation-not-allowed':
      return 'Email sign-up is currently unavailable. Please try again later.';
    default:
      return 'Could not complete sign-up. Please try again later. If you may have already registered, try signing in.';
  }
}
