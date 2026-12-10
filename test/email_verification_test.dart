import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/email_verification.dart';
import 'package:germanreminder/verifyEmailPage.dart';

class TestVerificationAccount implements VerificationAccount {
  @override
  String get email => 'learner@example.com';
  @override
  bool verified = false;
  int sends = 0, refreshes = 0;
  Object? sendError, refreshError;
  Completer<void>? pending;
  @override
  Future<void> send() async {
    sends++;
    if (pending != null) await pending!.future;
    if (sendError != null) throw sendError!;
  }

  @override
  Future<bool> refresh() async {
    refreshes++;
    if (refreshError != null) throw refreshError!;
    return verified;
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  late TestVerificationAccount account;
  late DateTime now;
  late Map<String, int> saved;
  EmailVerificationController create() => EmailVerificationController(
      account: account,
      saved: saved,
      now: () => now,
      persist: (value) async {
        saved = Map.from(value);
      });
  setUp(() {
    account = TestVerificationAccount();
    now = DateTime.utc(2026, 11, 28);
    saved = {};
  });

  test('send is explicit, single-flight, and persisted across reopening',
      () async {
    final controller = create();
    expect(account.sends, 0);
    account.pending = Completer<void>();
    final send = controller.send();
    await Future<void>.delayed(Duration.zero);
    await controller.send();
    expect(account.sends, 1);
    account.pending!.complete();
    await send;
    controller.dispose();
    final reopened = create();
    expect(reopened.sendWait, 60);
    await reopened.send();
    expect(account.sends, 1);
    now = now.add(const Duration(seconds: 60));
    await reopened.send();
    expect(account.sends, 2);
    reopened.dispose();
  });

  test('server throttling pauses send and check and survives restart',
      () async {
    account.sendError = FirebaseAuthException(code: 'too-many-requests');
    final controller = create();
    await controller.send();
    expect(controller.sendWait, 900);
    expect(controller.checkWait, 900);
    expect(controller.message, contains('Firebase may need longer'));
    controller.dispose();
    final reopened = create();
    await reopened.send();
    await reopened.check();
    expect(reopened.message, contains('Firebase may need longer'));
    expect(account.sends, 1);
    expect(account.refreshes, 0);
    now = now.add(const Duration(minutes: 15));
    account.sendError = null;
    await reopened.send();
    expect(account.sends, 2);
    reopened.dispose();
  });

  test('manual checks are throttled and only verified accounts pass', () async {
    final controller = create();
    await controller.check();
    expect(controller.verified, isFalse);
    await controller.check();
    expect(account.refreshes, 1);
    now = now.add(const Duration(seconds: 10));
    account.verified = true;
    await controller.check();
    expect(controller.verified, isTrue);
    await controller.send();
    expect(account.sends, 0);
    controller.dispose();
  });

  test('reload failures are handled and also back off without polling',
      () async {
    account.refreshError = FirebaseAuthException(code: 'too-many-requests');
    final controller = create();
    await controller.check();
    await controller.check();
    expect(account.refreshes, 1);
    expect(controller.sendWait, 900);
    expect(controller.verified, isFalse);
    controller.dispose();
  });

  test('network errors do not claim email was sent; dispose is safe in flight',
      () async {
    account.sendError = FirebaseAuthException(code: 'network-request-failed');
    final controller = create();
    await controller.send();
    expect(controller.message, contains('internet connection'));
    expect(controller.verified, isFalse);
    now = now.add(const Duration(minutes: 1));
    account.pending = Completer<void>();
    final pending = controller.send();
    await Future<void>.delayed(Duration.zero);
    controller.dispose();
    account.pending!.complete();
    await pending;
  });

  test('storage failure prevents unguarded email requests', () async {
    final controller = EmailVerificationController(
        account: account,
        saved: {},
        persist: (_) async => throw StateError('disk unavailable'));
    await controller.send();
    expect(account.sends, 0);
    expect(controller.message, isNotNull);
    controller.dispose();
  });

  testWidgets('opening and waiting never sends or polls; resume verifies',
      (tester) async {
    final controller = create();
    await tester.pumpWidget(MaterialApp(
        home: VerifyEmailPage(
            controller: controller,
            verifiedBuilder: (_) =>
                const Scaffold(body: Text('Verified home')))));
    await tester.pump(const Duration(seconds: 30));
    expect(account.sends, 0);
    expect(account.refreshes, 0);
    await tester.tap(find.text('Send verification email'));
    await tester.pumpAndSettle();
    expect(account.sends, 1);
    expect(find.text('Send again in 60s'), findsOneWidget);
    account.verified = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(account.refreshes, 1);
    expect(find.text('Verified home'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
