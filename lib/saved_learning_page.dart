import 'activity_lesson_page.dart';
import 'data/learning_activities.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/account_store.dart';
import 'data/review_store.dart';
import 'data/review_controller.dart';
import 'data/practice_session.dart';
import 'data/missions.dart';
import 'review_session_page.dart';
import 'practice_page.dart';
import 'mission_page.dart';

class SavedLearningPage extends StatefulWidget {
  const SavedLearningPage({super.key});
  @override
  State<SavedLearningPage> createState() => _SavedLearningPageState();
}

class _SavedLearningPageState extends State<SavedLearningPage> {
  late final account = AccountStore.current();
  late final missions = Future.wait([
    rootBundle.loadString('assets/missions_catalog_v1.json'),
    rootBundle.loadString('assets/missions_archive_v1.json')
  ]).then((s) => [
        ...decodeMissions(s[0], preview: kDebugMode),
        ...decodeMissions(s[1], preview: kDebugMode, archive: true)
      ]);
  Future<void> openReview(Map record) async {
    final storage = AccountReviewStorage(account);
    await serializedReviewUpdate(storage, () async {
      final value = storage.read();
      if (value == null) throw StateError('Missing review');
      final session = ReviewSession.fromMap(Map<String, dynamic>.from(record));
      await storage.write({...value, 'session': session.toMap()});
    });
    if (!mounted) return;
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                ReviewSessionPage(level: record['level'], storage: storage)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Saved learning sessions')),
      body: FutureBuilder<List<Mission>>(
          future: missions,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return const Center(
                  child: Text(
                      'Could not load saved mission content. Please try again later.'));
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            try {
              final review = AccountReviewStorage(account).read();
              final reviews = Map<String, dynamic>.from(
                  review?['sessionsV1'] as Map? ?? {});
              if (review?['session'] is Map)
                reviews[review!['session']['id']] = review['session'];
              final tests = account.get('testCheckpointsV1',
                  defaultValue: const <String, dynamic>{}) as Map;
              final ledger = account.get('missionSessionsV1') as Map?;
              final tiles = <Widget>[];
              final activities = AccountActivityStorage(account);
              for (final attempt
                  in activityAttempts(activities).where((a) => !a.complete)) {
                tiles.add(ListTile(
                    leading: Icon(attempt.lesson.area == ActivityArea.grammar
                        ? Icons.extension_outlined
                        : Icons.view_comfy_alt_outlined),
                    title: Text(
                        '${attempt.lesson.area.label} · ${attempt.lesson.level}'),
                    subtitle: Text(
                        '${attempt.lesson.title} · ${attempt.answers.length}/${attempt.lesson.questions.length} ${attempt.lesson.area == ActivityArea.grammar ? 'practice steps' : 'answers'} saved'),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ActivityLessonPage(
                                  lesson: attempt.lesson,
                                  storage: activities,
                                  attemptId: attempt.id)));
                      if (mounted) setState(() {});
                    }));
              }
              for (final raw in reviews.values) {
                final record = Map<String, dynamic>.from(raw);
                final session = ReviewSession.fromMap(record);
                if (session.complete) continue;
                tiles.add(ListTile(
                    leading: const Icon(Icons.style_outlined),
                    title: Text('Word review · ${session.level}'),
                    subtitle: Text(
                        '${session.position}/${session.ids.length} answers saved'),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () => openReview(record)));
              }
              for (final raw in tests.values) {
                final record = Map<String, dynamic>.from(raw);
                final session = PracticeSession.fromMap(record);
                session.dispose();
                if (session.complete) continue;
                tiles.add(ListTile(
                    leading: const Icon(Icons.quiz_outlined),
                    title: Text(
                        '${record['kind'] == 'quickVocabularyCheck' ? 'Quick check' : 'Topic test'} · ${record['level']}'),
                    subtitle: Text(
                        '${session.outcomes.length}/${session.cards.length} answers saved'),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PracticePage(
                                  cards: session.cards,
                                  level: record['level'],
                                  topic: record['topic'],
                                  limit: session.limit,
                                  quickCheck:
                                      record['kind'] == 'quickVocabularyCheck',
                                  resumeId: record['id'])));
                      if (mounted) setState(() {});
                    }));
              }
              for (final raw in (ledger?['attempts'] as Map? ?? {}).values) {
                final record = Map<String, dynamic>.from(raw);
                final definitions = snapshot.requireData.where((m) =>
                    m.id == record['missionId'] &&
                    m.version == record['contentVersion']);
                if (definitions.isEmpty) continue;
                final mission = definitions.first;
                MissionController.validateSnapshot(mission, record);
                if (record['position'] == mission.steps.length) continue;
                tiles.add(ListTile(
                    leading: const Icon(Icons.map_outlined),
                    title: Text(mission.title),
                    subtitle: Text(
                        '${record['position']}/${mission.steps.length} steps saved'),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () async {
                      final current = Map<String, dynamic>.from(
                          account.get('missionSessionsV1') as Map);
                      await account.put('missionSessionsV1', {
                        ...current,
                        'latest': {
                          ...current['latest'] as Map,
                          mission.id: record['id']
                        }
                      });
                      if (!context.mounted) return;
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => MissionPage(
                                  mission: mission,
                                  storage: AccountMissionStorage(account))));
                      if (mounted) setState(() {});
                    }));
              }
              return ListView(padding: const EdgeInsets.all(16), children: [
                const Text(
                    'Every saved attempt stays separate, including sessions started on another device.'),
                const SizedBox(height: 12),
                if (tiles.isEmpty)
                  const Text(
                      'No unfinished sessions. Start a review, test or mission to begin.'),
                ...tiles,
              ]);
            } catch (_) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Could not open saved sessions. Existing progress has not been reset.')));
            }
          }));
}
