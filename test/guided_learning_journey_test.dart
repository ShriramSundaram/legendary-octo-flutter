import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/review_controller.dart';
import 'package:germanreminder/data/review_scheduler.dart';
import 'package:germanreminder/learning_progress_panel.dart';
import 'package:germanreminder/learning_session_navigation.dart';
import 'package:germanreminder/learning_shell.dart';
import 'review_test_support.dart';

void main() {
  final now = DateTime(2026, 11, 30, 12);

  Future<void> tap(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Widget home(MemoryReviewStorage storage) => Scaffold(
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: LearningProgressPanel(
              guidedHome: true,
              storage: storage,
              loadCatalog: () async => reviewCatalog(count: 2),
              clock: () => now)));

  testWidgets('Home exposes four actions and keeps goals secondary',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: home(MemoryReviewStorage())));
    await tester.pumpAndSettle();
    expect(find.text('Choose your practice'), findsOneWidget);
    expect(find.text('Start here'), findsNothing);
    expect(find.text('Practise words'), findsOneWidget);
    expect(find.text('Practise grammar'), findsOneWidget);
    expect(find.text('Build sentences'), findsOneWidget);
    expect(find.text('Try a conversation'), findsOneWidget);
    expect(find.text('Learning goals'), findsNothing);
    await tap(tester, 'View progress & goals');
    expect(find.text('Learning goals'), findsOneWidget);
    expect(find.text('Start review'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'leave midway, resume next word, finish without claiming all goals',
      (tester) async {
    final storage = MemoryReviewStorage();
    await tester.pumpWidget(MaterialApp(home: home(storage)));
    await tester.pumpAndSettle();
    await tap(tester, 'Start words');
    expect(find.text('Word 1 of 2'), findsOneWidget);
    expect(find.text('Start practice'), findsNothing);
    await tap(tester, 'Reveal meaning');
    await tap(tester, 'Remembered');
    expect(find.text('Word 2 of 2'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Continue words'), findsOneWidget);
    await tap(tester, 'Continue words');
    expect(find.text('Word 2 of 2'), findsOneWidget);
    await tap(tester, 'Reveal meaning');
    await tap(tester, 'Again');
    expect(find.text('Session complete'), findsOneWidget);
    await tap(tester, 'Done for today');
    expect(find.textContaining('Activity completed today'), findsOneWidget);
    expect(find.text('Start words'), findsOneWidget);
    expect(find.text('Practise grammar'), findsOneWidget);
    expect(find.text('🌟 Daily word goal reached'), findsNothing);
    expect(storage.value!['progressV1']['goal'], 10);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('practice actions fit a narrow screen with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final storage = MemoryReviewStorage();
    final controller =
        ReviewController(reviewCatalog(count: 2), storage, clock: () => now);
    await controller.start('A1', null);
    await controller.answer(RecallAnswer.again,
        expectedPosition: 0, expectedItemId: controller.current!.item.id);
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: home(storage)));
    await tester.pumpAndSettle();
    await tap(tester, 'Continue words');
    expect(find.text('Word 2 of 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final completedToday in [true, false]) {
    testWidgets('recognises a completed test only today: $completedToday',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: LearningProgressPanel(
                      guidedHome: true,
                      storage: MemoryReviewStorage(),
                      clock: () => now,
                      loadCatalog: () async => reviewCatalog(count: 2),
                      loadHistory: () => [
                            {
                              'id': 'test',
                              'completedAt': now
                                  .subtract(
                                      Duration(days: completedToday ? 0 : 1))
                                  .toUtc()
                                  .toIso8601String(),
                              'correct': 2,
                              'wrong': 1,
                            }
                          ])))));
      await tester.pumpAndSettle();
      expect(find.textContaining('Activity completed today'),
          completedToday ? findsOneWidget : findsNothing);
      expect(find.text('Start words'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('finish unwinds nested activities to Home and refreshes it',
      (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LearningShell(
                            home: const Text('Your daily home'),
                            onHomeSelected: () => refreshes++,
                            learnBuilder: () => Builder(
                                builder: (context) => TextButton(
                                    onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) => Scaffold(
                                                body: TextButton(
                                                    onPressed: () =>
                                                        Navigator.push(context, MaterialPageRoute(builder: (context) => Scaffold(body: TextButton(onPressed: () => LearningSessionNavigation.finish(context), child: const Text('Done for today'))))),
                                                    child: const Text('Open saved activity'))))),
                                    child: const Text('Open activity'))),
                            wordsBuilder: () => const SizedBox(),
                            profileBuilder: (_) => const SizedBox()))),
                child: const Text('Sign in')))));
    await tap(tester, 'Sign in');
    await tap(tester, 'Learn');
    await tap(tester, 'Open activity');
    await tap(tester, 'Open saved activity');
    await tap(tester, 'Done for today');
    expect(find.text('Your daily home').hitTestable(), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    expect(refreshes, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
