import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/login_panel.dart';
import 'package:germanreminder/onboardingScreen.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('login fits small screen and keyboard at text scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final email = TextEditingController(), password = TextEditingController();
      addTearDown(email.dispose);
      addTearDown(password.dispose);
      var logins = 0, resets = 0, signups = 0;
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: LoginPanel(
                  email: email,
                  password: password,
                  obscurePassword: true,
                  onTogglePassword: () {},
                  onLogin: () => logins++,
                  onSignup: () => signups++,
                  onForgotPassword: () => resets++))));
      expect(tester.takeException(), isNull);
      final emailField = find.byKey(const Key('login-email'));
      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'learner@example.com');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(email.text, 'learner@example.com');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final passwordField = find.byKey(const Key('login-password'));
      final editable = tester.widget<EditableText>(find.descendant(
          of: passwordField, matching: find.byType(EditableText)));
      expect(editable.focusNode.hasFocus, isTrue);
      await tester.enterText(passwordField, 'secret123');
      final login = find.widgetWithText(FilledButton, 'Log in');
      await tester.ensureVisible(login);
      await tester.pumpAndSettle();
      expect(tester.getRect(login).bottom, lessThanOrEqualTo(340.1));
      await tester.tap(login);
      expect(logins, 1);
      for (final action in ['Forgot password?', 'Create an account']) {
        await tester.ensureVisible(find.text(action));
        await tester.pumpAndSettle();
        await tester.tap(find.text(action));
      }
      expect(resets, 1);
      expect(signups, 1);
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(email.text, 'learner@example.com');
      expect(password.text, 'secret123');
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('welcome login opens the dedicated login screen', (tester) async {
    await tester.pumpWidget(MaterialApp(home: OnBoardingScreen()));
    await tester.ensureVisible(find.text('Already have an account? Log in'));
    await tester.tap(find.text('Already have an account? Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPanel), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('three welcome steps and actions fit small screen at $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: OnBoardingScreen()));
      expect(find.text('How it works'), findsOneWidget);
      for (final step in [
        'Choose your practice',
        'Complete an activity',
        'Finish and come back'
      ]) {
        await tester.ensureVisible(find.text(step));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      final create = find.text('Create an account');
      await tester.ensureVisible(create);
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(find.text('Your German journey starts here.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
