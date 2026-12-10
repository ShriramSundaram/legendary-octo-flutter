import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/google_account_sign_in.dart';
import 'package:germanreminder/signupPage.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  testWidgets('Google needs no password and cannot run twice while pending',
      (tester) async {
    final pending = Completer<bool>();
    var requests = 0, entered = 0, emailRequests = 0;
    await tester.pumpWidget(MaterialApp(
        home: SignUpPage(
      register: (_, __) async {
        emailRequests++;
      },
      googleSignIn: () {
        requests++;
        return pending.future;
      },
      onAuthenticated: () => entered++,
    )));
    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    expect(requests, 1);
    expect(emailRequests, 0);
    expect(entered, 0);
    expect(
        tester.widget<TextField>(find.byKey(const Key('signup-email'))).enabled,
        isFalse);
    final submit =
        tester.widget<FilledButton>(find.byKey(const Key('signup-submit')));
    expect(submit.onPressed, isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull);
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(entered, 1);
    expect(requests, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('canceling Google keeps email draft and allows retry',
      (tester) async {
    var requests = 0, entered = 0;
    await tester.pumpWidget(MaterialApp(
        home: SignUpPage(
            googleSignIn: () async {
              requests++;
              return false;
            },
            onAuthenticated: () => entered++)));
    await tester.enterText(
        find.byKey(const Key('signup-email')), 'learner@example.com');
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(entered, 0);
    expect(find.text('learner@example.com'), findsOneWidget);
    expect(find.text('Could not sign in with Google'), findsNothing);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Google configuration error shows email fallback without raw error',
      (tester) async {
    var entered = 0;
    await tester.pumpWidget(MaterialApp(
        home: SignUpPage(
            googleSignIn: () async => throw FirebaseAuthException(
                code: 'operation-not-allowed',
                message: 'private backend details'),
            onAuthenticated: () => entered++)));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(entered, 0);
    expect(
        find.text(
            'Google sign-in is currently unavailable. You can use email to continue.'),
        findsOneWidget);
    expect(find.textContaining('private backend'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byKey(const Key('signup-email'))).enabled,
        isTrue);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('signup scrolls above keyboard at text scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: SignUpPage(googleSignIn: () async => false)));
      expect(tester.takeException(), isNull);
      final email = find.byKey(const Key('signup-email'));
      await tester.ensureVisible(email);
      await tester.enterText(email, 'learner@example.com');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      final confirm = find.byKey(const Key('signup-confirm-password'));
      await tester.ensureVisible(confirm);
      await tester.enterText(confirm, 'secret123');
      final submit = find.byKey(const Key('signup-submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(tester.getRect(submit).bottom, lessThanOrEqualTo(360.1));
      expect(find.text('learner@example.com'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('Google errors protect existing accounts and hide internal details', () {
    expect(
        googleSignInErrorMessage(FirebaseAuthException(
            code: 'account-exists-with-different-credential')),
        contains('existing method'));
    expect(
        googleSignInErrorMessage(const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError)),
        contains('configured'));
    expect(googleSignInErrorMessage(StateError('secret')),
        isNot(contains('secret')));
  });
}
