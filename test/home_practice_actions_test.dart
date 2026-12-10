import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/account_store.dart';
import 'package:germanreminder/data/learning_activities.dart';
import 'package:germanreminder/data/missions.dart';
import 'package:germanreminder/learning_progress_panel.dart';
import 'package:germanreminder/learning_home_actions.dart';
import 'package:germanreminder/learning_hub_page.dart';
import 'package:germanreminder/learning_area_selector.dart';
import 'package:germanreminder/activity_lesson_page.dart';
import 'package:germanreminder/mission_page.dart';
import 'learning_activities_test.dart' show ActivityBox;
import 'missions_test.dart' show pilotMissions;
import 'review_test_support.dart';

void main() {
  final lessons = decodeActivities(
      File('assets/learning_activities_v1.json').readAsStringSync());
  final now = DateTime(2026, 12, 1, 12);
  late AccountStore account;
  setUp(() {
    AccountStore.activeUid = 'learner';
    AccountStore.cloudWrite = null;
    account = AccountStore(ActivityBox(), 'learner');
  });
  tearDown(() {
    AccountStore.activeUid = null;
    AccountStore.cloudWrite = null;
  });

  Widget home({bool failWords = false}) => MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LearningProgressPanel(
                      guidedHome: true,
                      account: account,
                      storage: MemoryReviewStorage(),
                      clock: () => now,
                      loadCatalog: () async {
                        if (failWords)
                          throw const FormatException('Unavailable words');
                        return reviewCatalog(count: 2);
                      },
                      loadMissions: () async => pilotMissions(),
                      loadActivities: () async => lessons)))));

  Future<void> open(WidgetTester tester, String id) async {
    final button = find.byKey(ValueKey('home-open-$id'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  for (final entry in {
    'grammar': LearningArea.grammar,
    'sentences': LearningArea.sentences,
    'missions': LearningArea.missions,
  }.entries) {
    testWidgets('${entry.key} action opens only the selected practice area',
        (tester) async {
      await tester.pumpWidget(home());
      await tester.pumpAndSettle();
      await open(tester, entry.key);
      final hub = tester.widget<LearningHubPage>(find.byType(LearningHubPage));
      expect(hub.initialArea, entry.value);
      expect(hub.focused, isTrue);
      expect(find.byType(LearningAreaSelector), findsNothing);
      expect(find.text('Reveal meaning'), findsNothing);
      if (entry.key == 'grammar')
        expect(find.text('Explore verb'), findsOneWidget);
      if (entry.key == 'sentences')
        expect(find.text('Start sentence test'), findsOneWidget);
      if (entry.key == 'missions')
        expect(find.text('At the café'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final area in ActivityArea.values) {
    testWidgets('Home resumes ${area.name} directly at its saved step',
        (tester) async {
      final store = AccountActivityStorage(account);
      final lesson =
          lessons.firstWhere((l) => l.area == area && l.level == 'A1');
      final attempt = ActivityAttempt.start(lesson, now);
      await store.start(attempt);
      if (area == ActivityArea.grammar) {
        await store.submit(attempt.id, 0, now,
            choice: attempt.current.correctOption);
      }
      await tester.pumpWidget(home());
      await tester.pumpAndSettle();
      expect(
          find.text(area == ActivityArea.grammar
              ? 'Continue grammar'
              : 'Continue sentences'),
          findsOneWidget);
      await open(
          tester, area == ActivityArea.grammar ? 'grammar' : 'sentences');
      final page =
          tester.widget<ActivityLessonPage>(find.byType(ActivityLessonPage));
      expect(page.attemptId, attempt.id);
      expect(find.byType(LearningHubPage), findsNothing);
      expect(activityAttempts(store).single.answers.length,
          area == ActivityArea.grammar ? 1 : 0);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets(
      'Home continues a saved conversation without starting word recall',
      (tester) async {
    final mission = pilotMissions().single;
    final controller =
        MissionController(mission, AccountMissionStorage(account));
    await controller.begin();
    await tester.pumpWidget(home());
    await tester.pumpAndSettle();
    expect(find.text('Continue conversation'), findsOneWidget);
    await open(tester, 'missions');
    expect(find.byType(MissionPage), findsOneWidget);
    expect(find.text('Continue mission'), findsNothing);
    expect(find.text('Reveal meaning'), findsNothing);
    expect(AccountMissionStorage(account).read(mission.id)!['id'],
        controller.attempt!['id']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('word-loading failure leaves the other three activities usable',
      (tester) async {
    await tester.pumpWidget(home(failWords: true));
    await tester.pumpAndSettle();
    expect(find.text('Retry words'), findsOneWidget);
    expect(find.text('Practise grammar'), findsOneWidget);
    await open(tester, 'grammar');
    expect(find.text('Explore verb'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final width in [320.0, 393.0, 640.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('four action cards fit width $width at text scale $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final tapped = <String>[];
        await tester.pumpWidget(MaterialApp(
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: LearningHomeActions(actions: [
                          for (final id in [
                            'words',
                            'grammar',
                            'sentences',
                            'missions'
                          ])
                            LearningHomeAction(
                                id: id,
                                title: 'Practise $id',
                                instruction: 'Take part in this activity.',
                                button: 'Continue $id',
                                icon: Icons.play_arrow,
                                color: Colors.deepPurple,
                                status: 'A1 · 3/25 steps saved',
                                progress: 3 / 25,
                                onPressed: () => tapped.add(id))
                        ]))))));
        for (final id in ['words', 'grammar', 'sentences', 'missions'])
          await open(tester, id);
        expect(tapped, ['words', 'grammar', 'sentences', 'missions']);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
