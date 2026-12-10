import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

Future<void>? _googleInitialization;

/// Only runs after an explicit button tap. Firebase remains the account owner;
/// no profile documents or existing learning records are recreated here.
Future<bool> signInWithGoogle() async {
  try {
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    } else {
      try {
        await (_googleInitialization ??= GoogleSignIn.instance.initialize());
      } catch (_) {
        _googleInitialization =
            null; // Allow retry after a setup/network error.
        rethrow;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw FirebaseAuthException(code: 'missing-google-id-token');
      }
      await FirebaseAuth.instance
          .signInWithCredential(GoogleAuthProvider.credential(idToken: token));
    }
    return true;
  } on GoogleSignInException catch (error) {
    if (error.code == GoogleSignInExceptionCode.canceled) return false;
    rethrow;
  } on FirebaseAuthException catch (error) {
    if (error.code == 'popup-closed-by-user' ||
        error.code == 'cancelled-popup-request' ||
        error.code == 'web-context-cancelled') return false;
    rethrow;
  }
}

String googleSignInErrorMessage(Object error) {
  if (error is GoogleSignInException) {
    if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
        error.code == GoogleSignInExceptionCode.providerConfigurationError) {
      return 'Google sign-in is not configured for this app version yet. You can use email to continue.';
    }
    return 'Could not connect to Google. Check your connection and try again, or use email.';
  }
  final code = error is FirebaseAuthException
      ? error.code
      : error is PlatformException
          ? error.code
          : '';
  switch (code) {
    case 'account-exists-with-different-credential':
    case 'credential-already-in-use':
      return 'This email already has an account. Log in using your existing method to keep your saved progress.';
    case 'operation-not-allowed':
    case 'invalid-credential':
    case 'missing-google-id-token':
      return 'Google sign-in is currently unavailable. You can use email to continue.';
    case 'network-request-failed':
      return 'Could not connect. Check your internet connection and try again.';
    case 'too-many-requests':
      return 'Sign-in is temporarily limited. Please wait before trying again.';
    case 'user-disabled':
      return 'This account has been disabled. Please contact support.';
    default:
      return 'Could not sign in with Google. Please try again, or use email.';
  }
}
