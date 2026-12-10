import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/account_deletion_page.dart';
import 'package:germanreminder/data/support_links.dart';

class FakeSupport implements SupportLinks {
  final bodies = <String>[];
  bool available = true;
  int policy = 0, help = 0;
  @override
  Future<bool> composeDeletionEmail(String body) async {
    bodies.add(body);
    return available;
  }

  @override
  Future<bool> openPrivacyPolicy() async {
    policy++;
    return available;
  }

  @override
  Future<bool> openDeletionHelp() async {
    help++;
    return available;
  }
}

void main() {
  testWidgets(
      'device-only cleanup needs confirmation and does not prepare email',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final links = FakeSupport();
    var cleared = 0;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: AccountDeletionPage(
            accountEmail: 'learner@example.test',
            links: links,
            clearDeviceData: () async {
              cleared++;
            })));
    await tester.pumpAndSettle();
    final button = find.text('Clear device data and sign out');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cleared, 0);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Remove local data'));
    await tester.tap(find.text('Remove local data'));
    await tester.pumpAndSettle();
    expect(cleared, 1);
    expect(links.bodies, isEmpty);
    expect(find.textContaining('Cloud account deletion still needs'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('request body contains registered email but refuses newline injection',
      () {
    expect(deletionRequestBody(' learner@example.test '),
        contains('learner@example.test'));
    expect(deletionRequestBody('person@example.test\nBcc: other@example.test'),
        isNot(contains('Bcc:')));
    expect(deletionRequestBody(''), contains('[enter your registered email]'));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('free-plan request is explicit and fits 320px at scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final links = FakeSupport();
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: AccountDeletionPage(
              accountEmail: 'learner@example.test', links: links)));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(links.bodies, isEmpty);
      final prepare = find.text('Prepare deletion email');
      await tester.ensureVisible(prepare);
      await tester.tap(prepare);
      await tester.pumpAndSettle();
      expect(links.bodies.single, contains('learner@example.test'));
      expect(find.textContaining('Your account has not been deleted.'),
          findsOneWidget);
      expect(
          find.text(
              'Account deletion is not enabled in this build. Your account and saved data are unchanged.'),
          findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'missing email client exposes copy fallback without claiming submission',
      (tester) async {
    String? copied;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData')
        copied = call.arguments['text'] as String;
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final links = FakeSupport()..available = false;
    await tester.pumpWidget(MaterialApp(
        home: AccountDeletionPage(
            accountEmail: 'learner@example.test', links: links)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Prepare deletion email'));
    await tester.tap(find.text('Prepare deletion email'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open an email app.'), findsOneWidget);
    await tester.ensureVisible(find.text('Copy email request'));
    await tester.tap(find.text('Copy email request'));
    await tester.pumpAndSettle();
    expect(copied, contains('To: charmingshriram@gmail.com'));
    expect(copied, contains('learner@example.test'));
    expect(find.textContaining('Request copied.'), findsOneWidget);
    expect(find.textContaining('deleted successfully'), findsNothing);
  });

  testWidgets('privacy and external deletion help use their fixed routes',
      (tester) async {
    final links = FakeSupport();
    await tester.pumpWidget(MaterialApp(
        home: AccountDeletionPage(
            accountEmail: 'learner@example.test', links: links)));
    await tester.pumpAndSettle();
    for (final label in ['Privacy policy', 'Deletion help outside the app']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(links.policy, 1);
    expect(links.help, 1);
    expect(links.bodies, isEmpty);
  });
}
