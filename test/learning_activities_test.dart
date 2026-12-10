import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:germanreminder/data/account_store.dart';
import 'package:germanreminder/data/learning_activities.dart';
import 'package:germanreminder/data/cloud_records.dart';
import 'package:germanreminder/data/cloud_runtime.dart';
import 'package:germanreminder/activity_lesson_page.dart';
import 'package:germanreminder/learning_hub_page.dart';
import 'package:germanreminder/activity_board.dart';
import 'cloud_sync_test.dart'
    show MemoryCloudLocal, MemoryCloudTransport, engine;

class ActivityBox extends Fake implements Box {
  final rows = <dynamic, dynamic>{};
  bool fail = false;
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) => rows[key] ?? defaultValue;
  @override
  bool containsKey(dynamic key) => rows.containsKey(key);
  @override
  Future<void> put(dynamic key, dynamic value) async {
    if (fail) throw StateError('Disk full');
    rows[key] = jsonDecode(jsonEncode(value));
  }
}

void main() {
  final lessons = decodeActivities(
      File('assets/learning_activities_v1.json').readAsStringSync());
  final now = DateTime(2026, 11, 29, 12);
  late ActivityBox box;
  late AccountActivityStorage storage;
  setUp(() {
    box = ActivityBox();
    AccountStore.activeUid = 'alice';
    AccountStore.cloudWrite = null;
    storage = AccountActivityStorage(AccountStore(box, 'alice'));
  });
  tearDown(() {
    AccountStore.activeUid = null;
    AccountStore.cloudWrite = null;
  });
  test(
      'all 120 verbs have complete level forms and representative irregular/mood forms',
      () {
    const modes = {
      'A1': ['present', 'perfect', 'future'],
      'A2': ['present', 'perfect', 'preterite', 'future', 'pluperfect'],
      'B1': ['present', 'perfect', 'preterite', 'future', 'pluperfect'],
      'B2': [
        'present',
        'perfect',
        'preterite',
        'future',
        'pluperfect',
        'conditional'
      ],
      'C1': [
        'present',
        'perfect',
        'preterite',
        'future',
        'pluperfect',
        'conditional',
        'reported'
      ],
      'C2': [
        'present',
        'perfect',
        'preterite',
        'future',
        'pluperfect',
        'conditional',
        'reported',
        'futurePerfect'
      ],
    };
    final all = <String>{};
    for (final entry in modes.entries) {
      final rows =
          lessons.where((l) => l.level == entry.key && l.conjugation != null);
      final verbs = rows.map((l) => l.conjugation!.infinitive).toSet();
      expect(verbs, hasLength(20));
      expect(all.intersection(verbs), isEmpty);
      all.addAll(verbs);
      for (final verb in verbs)
        expect(
            rows
                .where((l) => l.conjugation!.infinitive == verb)
                .map((l) => l.conjugation!.tense)
                .toSet(),
            entry.value.toSet());
    }
    expect(all, hasLength(120));
    String form(String verb, String tense, int person) => lessons
        .singleWhere((l) =>
            l.conjugation?.infinitive == verb && l.conjugation?.tense == tense)
        .conjugation!
        .forms[person]['form']!;
    expect(form('wissen', 'present', 1), 'weißt');
    expect(form('bleiben', 'perfect', 2), 'ist geblieben');
    expect(form('anrufen', 'perfect', 0), 'habe angerufen');
    expect(form('finden', 'preterite', 1), 'fandest');
    expect(form('unterstützen', 'present', 1), 'unterstützt');
    expect(form('fordern', 'present', 3), 'fordern');
    expect(form('entwickeln', 'preterite', 4), 'entwickeltet');
    expect(form('empfehlen', 'conditional', 2), 'würde empfehlen');
    expect(form('ermitteln', 'reported', 0), 'ermittele');
    expect(form('darstellen', 'reported', 1), 'stellest dar');
    expect(form('rechtfertigen', 'perfect', 0), 'habe gerechtfertigt');
    expect(form('abwägen', 'reported', 2), 'wäge ab');
    expect(form('widersprechen', 'preterite', 2), 'widersprach');
    expect(
        form('vorwegnehmen', 'futurePerfect', 0), 'werde vorweggenommen haben');
  });
  for (final level in ['A2', 'C2']) {
    testWidgets('$level verb tables and form picker fit 320px with large text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: ActivityBoard(
                  area: ActivityArea.grammar,
                  level: level,
                  storage: storage,
                  load: () async => lessons))));
      await tester.pumpAndSettle();
      Future<void> scrollTo(String text) async {
        if (find.byType(ActivityLessonPage).evaluate().isNotEmpty &&
            find.text(text).evaluate().isNotEmpty) {
          await tester.ensureVisible(find.text(text));
          await tester.pumpAndSettle();
        }
        final target = find.text(text).hitTestable();
        for (var i = 0; i < 25 && target.evaluate().isEmpty; i++) {
          final page = find.byType(ActivityLessonPage);
          final scroll = page.evaluate().isEmpty
              ? find.byType(Scrollable).first
              : find
                  .descendant(of: page, matching: find.byType(Scrollable))
                  .first;
          if (page.evaluate().isEmpty) {
            await tester.drag(scroll, const Offset(0, -250));
          } else {
            await tester.dragFrom(
                const Offset(160, 650), const Offset(0, -350));
          }
          await tester.pumpAndSettle();
        }
        expect(target, findsOneWidget,
            reason:
                '${find.text(text).evaluate().isEmpty ? 'Missing text' : tester.getRect(find.text(text))}');
      }

      final lastForm = level == 'A2'
          ? 'Plusquamperfekt · Earlier past ✨'
          : 'Futur II · Completed future';
      await scrollTo(lastForm);
      await tester.tap(find.text(lastForm).hitTestable());
      await tester.pumpAndSettle();
      await scrollTo('Explore verb');
      await tester.tap(find.text('Explore verb').hitTestable());
      await tester.pumpAndSettle();
      expect(
          find.text(level == 'A2'
              ? 'ihr hattet gearbeitet'
              : 'ihr werdet abgewogen haben'),
          findsOneWidget);
      await scrollTo('Practise these forms');
      await tester.tap(find.text('Practise these forms').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  test(
      'Each level has 20 distinct verbs with progressive forms and frozen tables',
      () {
    final packs = lessons.where((l) => l.conjugation != null).toList();
    Set<String> verbs(String level, String tense) => packs
        .where((l) => l.level == level && l.conjugation!.tense == tense)
        .map((l) => l.conjugation!.infinitive)
        .toSet();
    final a1 = verbs('A1', 'present'), a2 = verbs('A2', 'present');
    expect(a1, hasLength(20));
    expect(a2, hasLength(20));
    expect(a1.intersection(a2), isEmpty);
    for (final tense in ['present', 'perfect', 'future']) {
      expect(verbs('A1', tense), a1);
    }
    for (final tense in [
      'present',
      'perfect',
      'preterite',
      'future',
      'pluperfect'
    ]) {
      expect(verbs('A2', tense), a2);
    }
    for (final l in packs) {
      final frozen = ActivityAttempt.start(l, now).lesson;
      expect(frozen.conjugation!.toMap(), l.conjugation!.toMap());
      expect(l.conjugation!.forms.map((f) => f['person']),
          ['ich', 'du', 'er / sie / es', 'wir', 'ihr', 'sie', 'Sie']);
      expect(l.questions.map((q) => q.answer),
          l.conjugation!.forms.map((f) => f['form']));
      expect(
          l.conjugation!.extension,
          (l.conjugation!.tense == 'future' &&
                  ['A1', 'A2'].contains(l.level)) ||
              (l.conjugation!.tense == 'pluperfect' && l.level == 'A2'));
    }
    ActivityLesson find(String verb, String tense) => packs.singleWhere((l) =>
        l.conjugation!.infinitive == verb && l.conjugation!.tense == tense);
    expect(
        find('verstehen', 'present').conjugation!.forms[0]['form'], 'verstehe');
    expect(find('verstehen', 'present').conjugation!.forms[3]['form'],
        'verstehen');
    expect(
        find('verstehen', 'perfect').questions.first.answer, 'habe verstanden');
    expect(
        find('verstehen', 'future').questions.first.answer, 'werde verstehen');
    expect(find('aufstehen', 'preterite').questions.first.answer, 'stand auf');
    expect(find('fahren', 'pluperfect').questions.first.answer, 'war gefahren');
  });
  testWidgets(
      'verb practice supports correction, typed draft recovery and next personal form',
      (tester) async {
    final lesson = lessons.first;
    final a = ActivityAttempt.start(lesson, now);
    await storage.start(a);
    Future<void> open() => tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(
            lesson: lesson, storage: storage, attemptId: a.id)));
    await open();
    await tester.enterText(find.byType(TextField), 'verstehen');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check form'));
    await tester.tap(find.text('Check form'));
    await tester.pumpAndSettle();
    expect(find.text('Compare and try it again'), findsOneWidget);
    expect(activityAttempts(storage).single.answers, isEmpty);
    await tester.enterText(find.byType(TextField), 'VeRsTeHe');
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await open();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'VeRsTeHe');
    await tester.ensureVisible(find.text('Check form'));
    await tester.tap(find.text('Check form'));
    await tester.pumpAndSettle();
    expect(find.text('✓ That’s the form!'), findsOneWidget);
    await tester.ensureVisible(find.text('Next form'));
    await tester.tap(find.text('Next form'));
    await tester.pumpAndSettle();
    expect(find.text('du ___'), findsOneWidget);
    expect(activityAttempts(storage).single.answers, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('grammar board switches the same verb to past and future',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ActivityBoard(
                area: ActivityArea.grammar,
                level: 'A1',
                storage: storage,
                load: () async => lessons))));
    await tester.pumpAndSettle();
    expect(find.text('verstehen · Präsens · Present'), findsOneWidget);
    await tester.ensureVisible(find.text('Perfekt · Past'));
    await tester.tap(find.text('Perfekt · Past'));
    await tester.pumpAndSettle();
    expect(find.text('verstehen · Perfekt · Past'), findsOneWidget);
    await tester.ensureVisible(find.text('Futur I · Future ✨'));
    await tester.tap(find.text('Futur I · Future ✨'));
    await tester.pumpAndSettle();
    expect(find.text('verstehen · Futur I · Future'), findsOneWidget);
    expect(find.textContaining('Optional extension'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('sentence completion shows score and corrections at large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original =
        lessons.firstWhere((l) => l.area == ActivityArea.sentences);
    final lesson = ActivityLesson.fromMap({
      ...original.toMap(),
      'questions': [original.questions.first.toMap()]
    });
    final a = ActivityAttempt.start(lesson, now);
    await storage.start(a);
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: ActivityLessonPage(
            lesson: lesson, storage: storage, attemptId: a.id)));
    for (final token in a.current.tokens) {
      final chip = find.widgetWithText(ActionChip, token).first;
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Check answer'));
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await tester.ensureVisible(find.text('See test result'));
    await tester.tap(find.text('See test result'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('What to review next'), findsOneWidget);
    expect(activityAttempts(storage).single.complete, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'lesson board retries a failed content load without losing saved answers',
      (tester) async {
    var calls = 0;
    final a = ActivityAttempt.start(lessons.first, now);
    await storage.start(a);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ActivityBoard(
                area: ActivityArea.grammar,
                level: 'A1',
                storage: storage,
                load: () async {
                  if (calls++ == 0) throw StateError('Read failed');
                  return lessons;
                }))));
    await tester.pumpAndSettle();
    expect(find.text('Could not load learning activities.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Continue saved lesson'), findsOneWidget);
    expect(activityAttempts(storage).single.id, a.id);
    await tester.pumpWidget(const SizedBox());
  });
  test('verb curriculum and sentence tests validate across all six levels', () {
    expect(lessons.length, 690);
    expect(lessons.fold<int>(0, (n, l) => n + l.questions.length), 5010);
    final expanded = lessons.where((l) => l.conjugation == null).toList();
    expect(expanded.length, 10);
    for (final lesson in expanded) {
      expect(lesson.questions.length, 25);
      expect(lesson.version, lesson.area == ActivityArea.grammar ? 3 : 2);
      expect(lesson.status, 'published');
      if (lesson.area == ActivityArea.grammar) {
        expect(
            lesson.questions.every(
                (q) => q.hint.startsWith('Complete the sentence to mean:')),
            isTrue);
      }
      expect(lesson.questions.map((q) => q.prompt).toSet().length, 25);
      final targets = lesson.questions
          .map((q) => q.ordering ? q.answer : q.workedExample)
          .toSet();
      expect(targets.length, 25);
    }
    for (final level in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
      for (final area in ActivityArea.values) {
        final lesson =
            lessons.firstWhere((l) => l.level == level && l.area == area);
        expect(lesson.questions.length, lesson.conjugation == null ? 25 : 7);
        expect(lesson.status, 'published');
        for (final q in lesson.questions) {
          if (q.ordering) {
            final available = List.generate(q.tokens.length, (i) => i),
                order = <int>[];
            for (final token in q.solutions.first.split(' ')) {
              final i = available.firstWhere((i) => q.tokens[i] == token);
              order.add(i);
              available.remove(i);
            }
            expect(q.accepts(order: order), isTrue);
            expect(() => q.accepts(order: List.filled(q.tokens.length, 0)),
                throwsFormatException);
          } else {
            expect(q.accepts(choice: q.correctOption), isTrue);
          }
        }
      }
    }
  });
  test(
      'submission checkpoints once, freezes choices, survives restart and keeps accounts separate',
      () async {
    final a = ActivityAttempt.start(lessons.first, now, random: Random(4));
    await storage.start(a);
    await storage.saveDraft(
        a.id, {'position': 0, 'questionId': a.current.id, 'choice': 0});
    final b =
        await storage.submit(a.id, 0, now, choice: a.current.correctOption);
    expect(b.answers.length, 1);
    expect(b.correct, 1);
    expect(() => storage.submit(a.id, 0, now, choice: 0), throwsStateError);
    await storage.setGoal(ActivityArea.grammar, 3);
    final reopened = AccountActivityStorage(AccountStore(box, 'alice'));
    expect(activityAttempts(reopened).single.toMap(), b.toMap());
    expect(reopened.read()['goals']['grammar'], 3);
    AccountStore.activeUid = 'bob';
    expect(() => reopened.read(), throwsStateError);
    expect(AccountActivityStorage(AccountStore(box, 'bob')).read()['attempts'],
        isEmpty);
  });
  test('failed answer retains previous saved checkpoint for retry', () async {
    final a = ActivityAttempt.start(lessons.first, now);
    await storage.start(a);
    box.fail = true;
    await expectLater(
        storage.submit(a.id, 0, now, choice: a.current.correctOption),
        throwsStateError);
    expect(activityAttempts(storage).single.answers, isEmpty);
    box.fail = false;
    expect(
        (await storage.submit(a.id, 0, now, choice: a.current.correctOption))
            .correct,
        1);
  });
  test(
      'replaying a lesson does not inflate daily goal and corrupt data is retained',
      () async {
    ActivityAttempt finish() {
      var a = ActivityAttempt.start(lessons.first, now);
      while (!a.complete) {
        a = a.answer(now, choice: a.current.correctOption);
      }
      return a;
    }

    final a = finish(), b = finish();
    final progress = ActivityProgress([a, b, a], ActivityArea.grammar, now);
    expect(progress.completedToday, 1);
    expect(progress.completedWeek, 1);
    expect(progress.answered, 14);
    final account = storage.account;
    await account.put(AccountActivityStorage.key, {'schemaVersion': 99});
    expect(() => storage.read(), throwsFormatException);
    expect(account.get(AccountActivityStorage.key), {'schemaVersion': 99});
  });
  test(
      'cloud restores attempts and both goals; stale device cannot rewind an answer',
      () async {
    final remote = MemoryCloudTransport(), local = MemoryCloudLocal();
    final first = engine(local, remote, 'a');
    final a = ActivityAttempt.start(lessons.first, now),
        b = a.answer(now, choice: 0);
    final ledger = {
      'schemaVersion': 1,
      'attempts': {b.id: b.toMap()},
      'goals': {'grammar': 2, 'sentences': 3}
    };
    await first.sync();
    await first.write(AccountActivityStorage.key, ledger);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await first.sync();
    final fresh = MemoryCloudLocal(), second = engine(fresh, remote, 'b');
    await second.sync();
    expect(fresh.values[AccountActivityStorage.key], ledger);
    await second.write(AccountActivityStorage.key, {
      ...ledger,
      'attempts': {a.id: a.toMap()}
    });
    expect(
        fresh.values[AccountActivityStorage.key]['attempts'][a.id]['answers'],
        hasLength(1));
    expect(isCloudLearningKey(AccountActivityStorage.key), isTrue);
    expect(isCloudLearningKey(AccountActivityStorage.draftKey), isFalse);
    final advanced = CloudRecord(
        kind: 'learningAttempt',
        key: b.id,
        writer: 'a' * 32,
        revision: 1,
        data: b.toMap(),
        at: now.toIso8601String());
    final stale = CloudRecord(
        kind: 'learningAttempt',
        key: a.id,
        writer: 'b' * 32,
        revision: 100,
        data: a.toMap(),
        at: now.toIso8601String());
    expect(mergeCloudRecord(advanced, stale), advanced);
    first.dispose();
    second.dispose();
  });
  test(
      'expanded 25-step snapshots fit cloud records and enforce a bounded limit',
      () {
    for (final lesson in lessons.where((l) => l.conjugation == null)) {
      var attempt = ActivityAttempt.start(lesson, now);
      while (!attempt.complete) {
        final q = attempt.current;
        if (q.ordering) {
          final available = List.generate(q.tokens.length, (i) => i);
          final order = <int>[];
          for (final token in q.answer.split(' ')) {
            final index = available.firstWhere((i) => q.tokens[i] == token);
            order.add(index);
            available.remove(index);
          }
          attempt = attempt.answer(now, order: order);
        } else {
          attempt = attempt.answer(now, choice: q.correctOption);
        }
      }
      final record = CloudRecord(
          kind: 'learningAttempt',
          key: attempt.id,
          writer: 'a' * 32,
          revision: 25,
          data: attempt.toMap(),
          at: now.toIso8601String());
      expect(utf8.encode(canonicalJson(record.data)).length, lessThan(200000));
      expect(ActivityAttempt.fromMap(record.data).answers.length, 25);
    }
    final original = lessons.firstWhere((l) => l.conjugation == null);
    final data = original.toMap();
    data['questions'] = List.generate(
        31, (i) => {...original.questions.first.toMap(), 'id': 'limit_$i'});
    expect(() => ActivityLesson.fromMap(data), throwsFormatException);
  });

  testWidgets('old six-step grammar session retains its frozen snapshot',
      (tester) async {
    final expanded = lessons.firstWhere(
        (l) => l.area == ActivityArea.grammar && l.conjugation == null);
    final old = ActivityLesson.fromMap({
      ...expanded.toMap(),
      'version': 1,
      'questions': expanded.questions.take(6).map((q) => q.toMap()).toList()
    });
    final attempt = ActivityAttempt.start(old, now);
    await storage.start(attempt);
    await storage.submit(attempt.id, 0, now,
        choice: attempt.current.correctOption);
    await tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(lesson: expanded, storage: storage)));
    expect(find.text('Practice step 2 of 6 · No test score'), findsOneWidget);
    expect(activityAttempts(storage).single.lesson.version, 1);
    expect(expanded.questions.length, 25);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'grammar guides missing phrases, explains attempts and resumes practice',
      (tester) async {
    final a = ActivityAttempt.start(
        lessons.firstWhere(
            (l) => l.area == ActivityArea.grammar && l.conjugation == null),
        now);
    await storage.start(a);
    await tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(
            lesson: a.lesson, storage: storage, attemptId: a.id)));
    expect(find.text(a.current.workedExample), findsNothing);
    expect(find.text(a.current.explanation), findsNothing);
    expect(find.text('Missing word or phrase'), findsOneWidget);
    expect(find.text('Check answer'), findsNothing);
    expect(find.text(a.current.choices[(a.current.correctOption! + 1) % 3]),
        findsNothing);
    expect(find.text('Next practice step'), findsNothing);
    expect(
        find.text(
            'Complete the sentence to mean: “I\'m staying home because I\'m ill.”'),
        findsOneWidget);
    await tester.enterText(find.byType(TextField), 'weil ich müde bin');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check my phrase'));
    await tester.tap(find.text('Check my phrase'));
    await tester.pumpAndSettle();
    expect(find.text(a.current.workedExample), findsOneWidget);
    expect(find.text(a.current.explanation), findsOneWidget);
    expect(find.text('Example for the requested meaning'), findsOneWidget);
    expect(find.textContaining('Your wording may still be valid German.'),
        findsOneWidget);
    expect(find.text('Wrong'), findsNothing);
    expect(activityAttempts(storage).single.answers, isEmpty);
    await tester.enterText(
        find.byType(TextField), a.current.answer.toUpperCase());
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(
            lesson: a.lesson, storage: storage, attemptId: a.id)));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        a.current.answer.toUpperCase());
    await tester.ensureVisible(find.text('Check my phrase'));
    await tester.tap(find.text('Check my phrase'));
    await tester.pumpAndSettle();
    expect(find.text('✓ Matches this exercise'), findsOneWidget);
    await tester.ensureVisible(find.text('Next practice step'));
    await tester.tap(find.text('Next practice step'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(
            lesson: a.lesson, storage: storage, attemptId: a.id)));
    expect(find.text('Practice step 2 of 25 · No test score'), findsOneWidget);
    expect(activityAttempts(storage).single.answers, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'older saved grammar receives the meaning without rewriting its snapshot',
      (tester) async {
    final reference = await tester.runAsync(() async => decodeActivities(
        await rootBundle.loadString('assets/learning_activities_v1.json')));
    expect(
        reference!
            .firstWhere((l) => l.id == 'grammar_b1_starter')
            .questions
            .first
            .hint,
        startsWith('Complete the sentence to mean:'));
    final current = lessons.firstWhere((l) => l.id == 'grammar_b1_starter');
    final old = ActivityLesson.fromMap({
      ...current.toMap(),
      'version': 2,
      'questions': current.questions
          .map((q) => {...q.toMap(), 'hint': current.objective})
          .toList()
    });
    final attempt = ActivityAttempt.start(old, now);
    await storage.start(attempt);
    final referenceQuestion =
        reference.firstWhere((l) => l.id == old.id).questions.first;
    expect(attempt.current.answer, referenceQuestion.answer);
    expect(attempt.current.workedExample, referenceQuestion.workedExample);
    await storage.saveDraft(attempt.id, {
      'position': 0,
      'questionId': attempt.current.id,
      'typedForm': 'weil ich müde bin',
      'order': <int>[]
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
          home: ActivityLessonPage(
              lesson: old, storage: storage, attemptId: attempt.id)));
      await rootBundle.loadString('assets/learning_activities_v1.json');
    });
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(
        find.text(
            'Complete the sentence to mean: “I\'m staying home because I\'m ill.”'),
        findsOneWidget,
        reason: find
            .byType(Text)
            .evaluate()
            .map((element) => (element.widget as Text).data)
            .join(' | '));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'weil ich müde bin');
    expect(activityAttempts(storage).single.lesson.version, 2);
    expect(activityAttempts(storage).single.lesson.questions.first.hint,
        old.objective);
    expect(activityAttempts(storage).single.answers, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('grammar completion has no test score', (tester) async {
    final original = lessons.firstWhere(
        (l) => l.area == ActivityArea.grammar && l.conjugation == null);
    final lesson = ActivityLesson.fromMap({
      ...original.toMap(),
      'questions': [original.questions.first.toMap()]
    });
    final a = ActivityAttempt.start(lesson, now);
    await storage.start(a);
    await tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(
            lesson: lesson, storage: storage, attemptId: a.id)));
    expect(find.text('Finish learning'), findsNothing);
    await tester.ensureVisible(find.text('Show the missing part'));
    await tester.tap(find.text('Show the missing part'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Finish learning'));
    await tester.tap(find.text('Finish learning'));
    await tester.pumpAndSettle();
    expect(find.text('Grammar learning complete'), findsOneWidget);
    expect(find.text('100%'), findsNothing);
    expect(
        find.text('Reviewed at your own pace · No test score'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('word chips support undo and persist local draft',
      (tester) async {
    final a = ActivityAttempt.start(
        lessons.firstWhere((l) => l.area == ActivityArea.sentences), now);
    await storage.start(a);
    await tester.pumpWidget(MaterialApp(
        home: ActivityLessonPage(
            lesson: a.lesson, storage: storage, attemptId: a.id)));
    final chip = find.byType(ActionChip).first;
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsOneWidget);
    expect(storage.readDraft(a.id)!['order'], hasLength(1));
    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byType(InputChip), findsNothing);
    expect(activityAttempts(storage).single.answers, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Learn keeps shared level when changing to Grammar on narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: LearningHubPage(
            activityStorage: storage,
            loadActivities: () async => lessons,
            wordsBuilder: (level) => Text('Words $level'))));
    await tester.tap(find.text('B2'));
    await tester.pump();
    await tester.tap(find.text('Grammar · Learn'));
    await tester.pumpAndSettle();
    final selectedTitle = lessons
        .firstWhere((l) => l.level == 'B2' && l.area == ActivityArea.grammar)
        .title;
    await tester.scrollUntilVisible(find.text(selectedTitle), 250,
        scrollable: find
            .descendant(
                of: find.byType(ActivityBoard),
                matching: find.byType(Scrollable))
            .first);
    expect(find.text(selectedTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
