import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/password_reset.dart';
import 'package:germanreminder/forgetPasswordPage.dart';

void main() {
  test('invalid input never sends; accepted request does not claim delivery',
      () async {
    var count = 0;
    final controller = PasswordResetController(
        sendEmail: (_) async {
          count++;
        },
        saveDeadline: (_) async {});
    await controller.request('');
    expect(count, 0);
    await controller.request('invalid');
    expect(count, 0);
    await controller.request('learner@example.com');
    expect(count, 1);
    expect(controller.message, contains('does not guarantee inbox delivery'));
    await controller.request('learner@example.com');
    expect(count, 1);
    controller.dispose();
  });
  test('duplicate requests are single-flight and deadline survives reopen',
      () async {
    var saved = 0, count = 0;
    var now = DateTime.utc(2026, 11, 28);
    final pending = Completer<void>();
    final controller = PasswordResetController(
        sendEmail: (_) async {
          count++;
          await pending.future;
        },
        saveDeadline: (value) async {
          saved = value;
        },
        now: () => now);
    final request = controller.request('learner@example.com');
    await Future<void>.delayed(Duration.zero);
    await controller.request('learner@example.com');
    expect(count, 1);
    pending.complete();
    await request;
    final reopened = PasswordResetController(
        sendEmail: (_) async {
          count++;
        },
        saveDeadline: (_) async {},
        deadline: saved,
        now: () => now);
    await reopened.request('learner@example.com');
    expect(count, 1);
    now = now.add(const Duration(minutes: 1));
    await reopened.request('learner@example.com');
    expect(count, 2);
    controller.dispose();
    reopened.dispose();
  });
  test('Firebase throttling pauses future requests; errors stay handled',
      () async {
    var saved = 0;
    final controller = PasswordResetController(sendEmail: (_) async {
      throw FirebaseAuthException(code: 'too-many-requests');
    }, saveDeadline: (value) async {
      saved = value;
    });
    await controller.request('learner@example.com');
    expect(controller.wait, 900);
    expect(saved, controller.deadline);
    expect(controller.message, contains('Firebase may need longer'));
    controller.dispose();
  });
  test('storage failure prevents unguarded sends', () async {
    var count = 0;
    final controller = PasswordResetController(
        sendEmail: (_) async {
          count++;
        },
        saveDeadline: (_) async => throw StateError('disk'));
    await controller.request('learner@example.com');
    expect(count, 0);
    expect(controller.message, contains('Could not request'));
    controller.dispose();
  });
  testWidgets('request keeps address and displays spam guidance with cooldown',
      (tester) async {
    var count = 0;
    final controller = PasswordResetController(
        sendEmail: (_) async {
          count++;
        },
        saveDeadline: (_) async {});
    await tester.pumpWidget(
        MaterialApp(home: ForgetPasswordPage(controller: controller)));
    await tester.enterText(find.byType(TextField), 'learner@example.com');
    final button = find.text('Request reset email');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(find.text('Request again in 60s'), findsOneWidget);
    expect(find.text('learner@example.com'), findsOneWidget);
    expect(find.textContaining('does not guarantee inbox delivery'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
