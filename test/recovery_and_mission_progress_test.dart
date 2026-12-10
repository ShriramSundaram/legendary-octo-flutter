import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/practice_session.dart';
import 'package:germanreminder/data/mission_progress.dart';
import 'package:germanreminder/data/missions.dart';
import 'missions_test.dart' show pilotMissions, MemoryMissionStorage;

class SavedClock extends Stopwatch {
  Duration value = const Duration(seconds: 8);
  @override
  Duration get elapsed => value;
  @override
  int get elapsedMilliseconds => value.inMilliseconds;
}

void main() {
  test('later answers cannot mutate an earlier saved test checkpoint', () {
    final cards = List.generate(
        2,
        (i) => PracticeCard(
            id: 'q$i',
            prompt: 'Question',
            answer: 'Yes',
            explanation: 'Explanation',
            options: const ['Yes', 'No'],
            correctOption: 0));
    final session = PracticeSession(cards)
      ..start()
      ..select(0)
      ..submit();
    final saved = session.toMap();
    session.next();
    session.select(1);
    session.submit();
    expect((saved['outcomes'] as List).length, 1);
    final restored = PracticeSession.fromMap(saved);
    expect(restored.correct, 1);
    expect(restored.wrong, 0);
    session.dispose();
    restored.dispose();
  });
  final cards = List.generate(
      2,
      (i) => PracticeCard(
          id: 'q$i',
          prompt: 'Question $i',
          answer: 'Yes',
          explanation: 'Explanation',
          options: const ['Yes', 'No'],
          correctOption: 0));
  test(
      'frozen test restores feedback and never counts a submitted answer twice',
      () {
    final original = PracticeSession(cards,
        limit: const Duration(seconds: 10), clock: SavedClock());
    original.start();
    original.select(1);
    original.submit();
    final restored = PracticeSession.fromMap(original.toMap());
    expect(restored.cards.first.prompt, 'Question 0');
    expect(restored.wrong, 1);
    expect(restored.feedback, isTrue);
    expect(restored.remaining, const Duration(seconds: 2));
    restored.submit();
    expect(restored.wrong, 1);
    restored.next();
    expect(restored.index, 1);
    expect(restored.outcomes.length, 1);
    expect(restored.remaining!.inMilliseconds, lessThanOrEqualTo(2000));
    original.dispose();
    restored.dispose();
  });
  test(
      'invalid saved test never silently resets or accepts altered correctness',
      () {
    final session = PracticeSession(cards)
      ..start()
      ..select(0)
      ..submit();
    final raw = session.toMap();
    raw['outcomes'] = [
      {'id': 'q0', 'mode': 'recognition', 'selection': 1, 'correct': true}
    ];
    expect(() => PracticeSession.fromMap(raw), throwsFormatException);
    session.dispose();
  });
  test(
      'mission goals count one distinct scenario per day; accuracy preserves wrong first choices',
      () async {
    final mission = pilotMissions().single, store = MemoryMissionStorage();
    final controller = MissionController(mission, store);
    final history = <Map<String, dynamic>>[];
    for (var replay = 0; replay < 2; replay++) {
      await controller.begin();
      while (!controller.complete) {
        final step = mission.steps[controller.position];
        final wrong = controller.position == 0;
        await controller.submit(
            wrong ? (step.correct + 1) % step.choices.length : step.correct,
            expectedPosition: controller.position,
            textMode: true);
        if (wrong)
          await controller.submit(step.correct,
              expectedPosition: controller.position,
              textMode: true,
              retry: true);
        await controller.advance(expectedPosition: controller.position);
      }
      history.add({...controller.attempt!, 'completedDay': '2026-11-29'});
    }
    final progress = MissionProgress.fromHistory(
        [mission], [...history, history.first], DateTime(2026, 11, 29, 18));
    expect(progress.today, 1);
    expect(progress.week, 1);
    expect(progress.answered, mission.steps.length * 2);
    expect(progress.correct, (mission.steps.length - 1) * 2);
  });
  test(
      'mission credit stays on its saved day instead of moving with UTC/local conversion',
      () async {
    final mission = pilotMissions().single,
        c = MissionController(pilotMissions().single, MemoryMissionStorage());
    await c.begin();
    while (!c.complete) {
      await c.submit(mission.steps[c.position].correct,
          expectedPosition: c.position, textMode: true);
      await c.advance(expectedPosition: c.position);
    }
    final record = {
      ...c.attempt!,
      'completedDay': '2026-11-28',
      'completedAt': '2026-11-29T01:00:00Z'
    };
    final progress = MissionProgress.fromHistory(
        [mission], [record], DateTime(2026, 11, 29, 18));
    expect(progress.today, 0);
    expect(progress.week, 1);
  });
}
