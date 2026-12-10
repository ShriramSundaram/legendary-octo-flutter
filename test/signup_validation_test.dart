import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/signupPage.dart';
import 'package:germanreminder/data/signup_validation.dart';

void main() {
  Future<void> submit(WidgetTester tester) async {
    final button = find.byKey(const Key('signup-submit'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, List<String> values) async {
    for (var index = 0; index < values.length; index++) {
      await tester.enterText(find.byType(TextField).at(index), values[index]);
    }
  }

  final invalid = [
    ['', '', '', 'Please enter your email address.'],
    [
      'invalid',
      'secret123',
      'secret123',
      'Please enter a valid email address.'
    ],
    ['learner@example.com', '', '', 'Please enter a password.'],
    ['learner@example.com', '   ', '   ', 'Please enter a password.'],
    [
      'learner@example.com',
      'short',
      'short',
      'Use at least 6 characters for your password.'
    ],
    ['learner@example.com', 'secret123', '', 'Please confirm your password.'],
    ['learner@example.com', 'secret123', 'other123', 'Passwords do not match.'],
  ];
  for (var i = 0; i < invalid.length; i++) {
    testWidgets('invalid signup $i never calls the native auth plugin',
        (tester) async {
      var requests = 0;
      await tester
          .pumpWidget(MaterialApp(home: SignUpPage(register: (_, __) async {
        requests++;
      })));
      await fill(tester, invalid[i].take(3).toList());
      await submit(tester);
      expect(find.text(invalid[i][3]), findsOneWidget);
      expect(requests, 0);
      expect(find.text('channel-error'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('valid signup submits normalized credentials once while busy',
      (tester) async {
    var requests = 0;
    final pending = Completer<void>();
    await tester.pumpWidget(
        MaterialApp(home: SignUpPage(register: (email, password) async {
      requests++;
      expect(email, 'learner@example.com');
      expect(password, 'secret123');
      await pending.future;
    })));
    await fill(tester, [' learner@example.com ', 'secret123', 'secret123']);
    await submit(tester);
    await submit(tester);
    expect(requests, 1);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Account created'), findsOneWidget);
    expect(find.textContaining('tap Send verification email'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('channel error is recoverable and keeps entered details',
      (tester) async {
    var requests = 0;
    await tester
        .pumpWidget(MaterialApp(home: SignUpPage(register: (_, __) async {
      requests++;
      throw FirebaseAuthException(code: 'channel-error');
    })));
    await fill(tester, ['learner@example.com', 'secret123', 'secret123']);
    await submit(tester);
    expect(find.text('channel-error'), findsNothing);
    expect(find.textContaining('Close and reopen the app'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('learner@example.com'), findsOneWidget);
    expect(requests, 1); // No automatic retry of account creation.
    expect(tester.takeException(), isNull);
  });

  test('platform and auth errors have useful messages without raw details', () {
    expect(signupErrorMessage(PlatformException(code: 'channel-error')),
        contains('sign-up service'));
    expect(signupErrorMessage(FirebaseAuthException(code: 'too-many-requests')),
        contains('wait'));
    expect(
        signupErrorMessage(FirebaseAuthException(code: 'email-already-in-use')),
        contains('signing in'));
    expect(signupErrorMessage(StateError('private backend details')),
        isNot(contains('private')));
  });
}
