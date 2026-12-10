import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/activity_lesson_page.dart';
import 'package:germanreminder/data/account_store.dart';
import 'package:germanreminder/data/learning_activities.dart';
import 'package:germanreminder/data/verb_english.dart';
import 'learning_activities_test.dart' show ActivityBox;

void main() {
  final lessons = decodeActivities(
      File('assets/learning_activities_v1.json').readAsStringSync());
  final offer = lessons.firstWhere((l) =>
      l.conjugation?.infinitive == 'anbieten' &&
      l.conjugation?.tense == 'pluperfect');
  VerbConjugation verb(String word, String tense) => VerbConjugation.fromMap({
        ...lessons
            .firstWhere((l) => l.conjugation?.infinitive == word)
            .conjugation!
            .toMap(),
        'tense': tense
      });
  tearDown(() {
    AccountStore.activeUid = null;
    AccountStore.cloudWrite = null;
  });

  test(
      'all 120 verbs and every bundled personal/tense form have English equivalents',
      () {
    final verbs = <String>{};
    var count = 0;
    for (final l in lessons.where((l) => l.conjugation != null)) {
      final v = l.conjugation!;
      verbs.add(v.infinitive);
      for (final row in v.forms) {
        final english = englishVerbForm(v, row['person']!);
        expect(english, isNotNull,
            reason: '${v.infinitive} ${v.tense} ${row['person']}');
        expect(english, isNot(contains('null')));
        count++;
      }
    }
    expect(verbs.length, 120);
    expect(count, 4760);
  });
  test('offered translation respects tense, auxiliary and reported-speech mood',
      () {
    for (final entry in {
      'present': 'he offers',
      'perfect': 'he has offered',
      'preterite': 'he offered',
      'pluperfect': 'he had offered',
      'future': 'he will offer',
      'conditional': 'he would offer',
      'reported': 'he offers (reported speech)',
      'futurePerfect': 'he will have offered',
    }.entries) {
      expect(englishVerbForm(verb('anbieten', entry.key), 'er'), entry.value);
    }
    expect(englishVerbForm(offer.conjugation!, 'wir'), 'we had offered');
    expect(
        englishVerbForm(offer.conjugation!, 'Sie'), 'you (formal) had offered');
  });
  test('English irregular verbs and person agreement are explicit', () {
    expect(englishVerbForm(verb('sein', 'present'), 'ich'), 'I am');
    expect(englishVerbForm(verb('sein', 'present'), 'er'), 'he is');
    expect(englishVerbForm(verb('sein', 'preterite'), 'wir'), 'we were');
    expect(englishVerbForm(verb('geben', 'perfect'), 'wir'), 'we have given');
    expect(englishVerbForm(verb('verstehen', 'pluperfect'), 'ich'),
        'I had understood');
    expect(
        englishVerbForm(verb('aufstehen', 'future'), 'wir'), 'we will get up');
  });
  test('unmapped saved verbs are not translated by guessing', () {
    final unknown = VerbConjugation.fromMap(
        {...offer.conjugation!.toMap(), 'infinitive': 'unknown_saved_verb'});
    expect(englishVerbForm(unknown, 'wir'), isNull);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'verb is in the exercise body and English appears after reveal at scale $scale',
        (t) async {
      t.view.physicalSize = const Size(320, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      AccountStore.activeUid = 'learner';
      AccountStore.cloudWrite = null;
      final storage =
          AccountActivityStorage(AccountStore(ActivityBox(), 'learner'));
      var attempt = ActivityAttempt.start(offer, DateTime(2026, 12, 10));
      for (var i = 0; i < 3; i++)
        attempt = attempt.answer(DateTime(2026, 12, 10),
            choice: attempt.current.correctOption);
      await storage.start(attempt);
      final before = jsonEncode(storage.read());
      await t.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: ActivityLessonPage(
              lesson: offer, storage: storage, attemptId: attempt.id)));
      await t.pumpAndSettle();
      expect(find.text('Verb practice'), findsOneWidget);
      final heading = find.byKey(const Key('practice-verb'));
      expect(t.widget<Text>(heading).data, 'Verb: anbieten');
      expect(
          find.ancestor(
              of: heading, matching: find.byType(SingleChildScrollView)),
          findsOneWidget);
      expect(find.text('to offer'), findsOneWidget);
      expect(find.byKey(const Key('verb-english-answer')), findsNothing);
      expect(jsonEncode(storage.read()), before);
      final show = find.text('Show form');
      await t.ensureVisible(show);
      await t.tap(show);
      await t.pumpAndSettle();
      final translation = find.byKey(const Key('verb-english-answer'));
      await t.ensureVisible(translation);
      await t.pumpAndSettle();
      expect(t.widget<Text>(translation).data, 'English: we had offered');
      expect(
          jsonEncode(storage.read()), before); // Reveal does not submit a step.
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
