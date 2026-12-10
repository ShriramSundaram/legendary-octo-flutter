import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:germanreminder/data/offline_vocabulary.dart';
import 'package:germanreminder/data/offline_vocabulary_loader.dart';
import 'package:germanreminder/data/reminder_controller.dart';
import 'package:germanreminder/reminder_panel.dart';
import 'package:germanreminder/word_reminder.dart';
import 'package:germanreminder/vocabulary_browser_widgets.dart';
import 'reminder_test_support.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);
  late MemoryReminderStorage store;
  late FakeReminderBackend backend;
  late ReminderController controller;
  Future<void> initializeController() async {
    store = MemoryReminderStorage();
    backend = FakeReminderBackend();
    controller = ReminderController(store, backend);
    await controller.refresh();
  }

  tearDown(() => controller.dispose());

  Future<void> tap(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Widget launcher() => MaterialApp(
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () => showWordReminder(context,
                      itemId: 'word_key',
                      level: 'A2',
                      german: 'der Hausschlüssel',
                      meaning: 'house key',
                      controller: controller),
                  child: const Text('Choose word')))));

  testWidgets('word and delay are confirmed before scheduling the chosen ID',
      (tester) async {
    await initializeController();
    await tester.pumpWidget(launcher());
    await tap(tester, 'Choose word');
    expect(find.text('der Hausschlüssel'), findsOneWidget);
    expect(find.text('house key'), findsOneWidget);
    expect(controller.settings.hasTimer, isFalse);
    await tap(tester, '5 min');
    await tap(tester, 'Set reminder');
    expect(controller.settings.itemId, 'word_key');
    expect(controller.settings.timerLevel, 'A2');
    expect(
        controller.settings.totalMs, const Duration(minutes: 5).inMilliseconds);
    expect(backend.jobs[2100]!.payload.itemId, 'word_key');
    expect(find.text('Reminder set for der Hausschlüssel.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'cancel preserves the active word; replacement requires confirmation',
      (tester) async {
    await initializeController();
    await controller.startTimer(const Duration(minutes: 30),
        level: 'A1', itemId: 'old_word');
    final original = controller.settings.timerRevision;
    await tester.pumpWidget(launcher());
    await tap(tester, 'Choose word');
    expect(find.text('This replaces your active word timer.'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(controller.settings.itemId, 'old_word');
    expect(controller.settings.timerRevision, original);
    await tap(tester, 'Choose word');
    await tap(tester, 'Replace reminder');
    expect(controller.settings.itemId, 'word_key');
    expect(controller.settings.timerLevel, 'A2');
    expect(controller.settings.timerRevision, isNot(original));
    await tester.pumpWidget(const SizedBox());
  });

  for (final failure in ['permission', 'account']) {
    testWidgets('$failure failure does not claim a reminder was set',
        (tester) async {
      await initializeController();
      await tester.pumpWidget(launcher());
      await tap(tester, 'Choose word');
      if (failure == 'permission')
        backend.granted = false;
      else
        store.current = false;
      await tap(tester, 'Set reminder');
      expect(backend.jobs, isEmpty);
      expect(controller.settings.hasTimer, isFalse);
      expect(find.text('Reminder set for der Hausschlüssel.'), findsNothing);
      expect(
          find.textContaining('Could not set the reminder.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('picker searches meanings and preserves the selected word level',
      (tester) async {
    await initializeController();
    const entries = [
      OfflineWord('word_house', 'A1', 'das Haus', 'house', ''),
      OfflineWord('word_key', 'A2', 'der Hausschlüssel', 'house key', '')
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ReminderWordPickerPage(
                                controller: controller,
                                initialLevel: 'A2',
                                loadWords: () async => entries))),
                    child: const Text('Home'))))));
    await tap(tester, 'Home');
    await tester.enterText(find.byType(TextField), 'HOUSE KEY');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    expect(find.text('das Haus'), findsNothing);
    await tap(tester, 'der Hausschlüssel');
    await tap(tester, 'Set reminder');
    expect(controller.settings.itemId, 'word_key');
    expect(controller.settings.timerLevel, 'A2');
    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(ReminderWordPickerPage), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'external word choice updates the pinned Home word and keeps it larger than time',
      (tester) async {
    await initializeController();
    final vocabulary = await tester.runAsync(() => loadOfflineVocabulary());
    final entries = vocabulary!.words.take(2).toList();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ReminderPanel(
                    level: entries[0].level,
                    word: entries[0].display,
                    itemId: entries[0].id,
                    controller: controller)))));
    await tester.pumpAndSettle();
    await tester.runAsync(() => controller.startTimer(
        const Duration(minutes: 5),
        level: entries[1].level,
        itemId: entries[1].id));
    await tester.pumpAndSettle();
    final word =
        tester.widget<Text>(find.byKey(const ValueKey('reminder-word')));
    final timer =
        tester.widget<Text>(find.byKey(const ValueKey('reminder-countdown')));
    expect(word.data, entries[1].german);
    expect(word.style!.fontSize, greaterThan(timer.style!.fontSize!));
    expect(find.text(entries[1].meaning), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('word picker and My Words help stay usable on a small screen',
      (tester) async {
    await initializeController();
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: ReminderWordPickerPage(
            controller: controller,
            loadWords: () async => [
                  const OfflineWord(
                      'word_key', 'A1', 'der Hausschlüssel', 'house key', '')
                ])));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('der Hausschlüssel'), 120,
        scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: MyWordsGuide())));
    expect(find.textContaining('Tap + to save your own German words'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
