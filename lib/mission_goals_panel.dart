import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/account_store.dart';
import 'data/missions.dart';
import 'data/review_store.dart';
import 'mission_review_goal.dart';
import 'mission_page.dart';
import 'data/mission_progress.dart';

List<({Mission mission, Map<String, dynamic> attempt})> completedMissionGoals(
    List<Mission> definitions, List<Map<String, dynamic>> history) {
  final latest = <String, ({Mission mission, Map<String, dynamic> attempt})>{};
  for (final saved in history) {
    final definition = definitions
        .where((m) =>
            m.id == saved['missionId'] && m.version == saved['contentVersion'])
        .firstOrNull;
    if (definition == null)
      throw const FormatException('Missing saved mission');
    MissionController.validateSnapshot(definition, saved);
    if (saved['position'] != definition.steps.length) continue;
    final completed = DateTime.tryParse(saved['completedAt']?.toString() ?? '');
    if (completed == null)
      throw const FormatException('Missing completion time');
    final previous = latest[definition.id];
    if (previous == null ||
        completed.isAfter(DateTime.parse(previous.attempt['completedAt']))) {
      latest[definition.id] = (mission: definition, attempt: saved);
    }
  }
  return latest.values.toList()
    ..sort((a, b) => (b.attempt['completedAt'] as String)
        .compareTo(a.attempt['completedAt'] as String));
}

class MissionGoalsPanel extends StatefulWidget {
  const MissionGoalsPanel(
      {super.key,
      required this.account,
      this.compact = false,
      this.loadMissions});
  final AccountStore account;
  final bool compact;
  final Future<List<Mission>> Function()? loadMissions;
  @override
  State<MissionGoalsPanel> createState() => _MissionGoalsPanelState();
}

class _MissionGoalsPanelState extends State<MissionGoalsPanel> {
  bool expanded = false;
  bool showActivity = false;
  late final data = widget.loadMissions?.call() ??
      Future.wait([
        rootBundle.loadString('assets/missions_catalog_v1.json'),
        rootBundle.loadString('assets/missions_archive_v1.json'),
      ]).then((s) => [
            ...decodeMissions(s[0], preview: kDebugMode),
            ...decodeMissions(s[1], preview: kDebugMode, archive: true),
          ]);
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Mission>>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Text('Could not load mission review goals.');
        if (!snapshot.hasData)
          return const LinearProgressIndicator(
              semanticsLabel: 'Loading conversation goals');
        try {
          final storage = AccountMissionStorage(widget.account);
          final review = AccountReviewStorage(widget.account);
          final history = storage.history();
          final ids = <String>{};
          for (final m in snapshot.requireData) {
            if (!ids.add(m.id)) continue;
            final saved = storage.read(m.id);
            if (saved != null && !history.any((r) => r['id'] == saved['id']))
              history.add(saved);
          }
          final records = completedMissionGoals(snapshot.requireData, history);
          final progress = MissionProgress.fromHistory(
              snapshot.requireData, history, DateTime.now());
          final savedGoal = widget.account.get('missionDailyGoalV1');
          final goal = savedGoal is int && savedGoal >= 1 && savedGoal <= 5
              ? savedGoal
              : 1;
          final latestDefinitions = <String, Mission>{};
          for (final mission in snapshot.requireData) {
            if ((latestDefinitions[mission.id]?.version ?? 0) < mission.version)
              latestDefinitions[mission.id] = mission;
          }
          final chosenLevel =
              widget.account.get('CurrentLevel', defaultValue: 'A1');
          final available = latestDefinitions.values
              .where((m) => m.level == chosenLevel)
              .toList();
          Mission? nextMission;
          for (final mission in available) {
            final saved = storage.read(mission.id);
            if (saved != null && saved['position'] < mission.steps.length) {
              nextMission = snapshot.requireData
                      .where((m) =>
                          m.id == mission.id &&
                          m.version == saved['contentVersion'])
                      .firstOrNull ??
                  mission;
              break;
            }
          }
          nextMission ??= available
                  .where((m) => !records.any((r) => r.mission.id == m.id))
                  .firstOrNull ??
              available.firstOrNull;
          final pending = records
              .where((r) =>
                  missionReviewedCount(r.mission, r.attempt, review.read()) <
                  r.mission.usefulWords.toSet().length)
              .toList();
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.compact) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                ],
                Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Your conversation goal',
                          style: Theme.of(context).textTheme.titleMedium),
                      TextButton(
                          onPressed: () async {
                            final chosen = await showModalBottomSheet<int>(
                                context: context,
                                showDragHandle: true,
                                builder: (context) => SafeArea(
                                    child: SingleChildScrollView(
                                        child: Padding(
                                            padding: const EdgeInsets.all(24),
                                            child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Text(
                                                      'Daily mission goal'),
                                                  for (final n in [1, 2, 3, 5])
                                                    ListTile(
                                                        title: Text(
                                                            '$n ${n == 1 ? 'mission' : 'missions'} per day'),
                                                        trailing: n == goal
                                                            ? const Icon(
                                                                Icons.check)
                                                            : null,
                                                        onTap: () =>
                                                            Navigator.pop(
                                                                context, n)),
                                                ])))));
                            if (chosen != null) {
                              try {
                                await widget.account
                                    .put('missionDailyGoalV1', chosen);
                                if (mounted) setState(() {});
                              } catch (_) {
                                if (context.mounted)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Could not save mission goal. Please retry.')));
                              }
                            }
                          },
                          child: const Text('Edit mission goal')),
                    ]),
                Text('${progress.today} / $goal missions today',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                    value: (progress.today / goal).clamp(0.0, 1.0),
                    minHeight: 10,
                    semanticsLabel: 'Daily mission goal',
                    semanticsValue: '${progress.today} of $goal missions'),
                const SizedBox(height: 8),
                if (!widget.compact)
                  Text(progress.today >= goal
                      ? '🎉 Conversation goal reached!'
                      : 'Complete a real-life conversation to reach your mission goal.'),
                if (!widget.compact)
                  const Text(
                      'Word reviews and conversation missions have separate goals. Replaying the same mission today does not add another goal credit.'),
                if (!widget.compact)
                  Text(
                      '${progress.week} mission completions in the last 7 days'),
                if (nextMission != null)
                  FilledButton.icon(
                      icon: const Icon(Icons.map_outlined),
                      label: Text(
                          storage.read(nextMission.id)?['position'] != null &&
                                  storage.read(nextMission.id)!['position'] <
                                      nextMission.steps.length
                              ? 'Continue a mission'
                              : 'Start a mission'),
                      onPressed: () async {
                        final selected = nextMission!;
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => MissionPage(
                                    mission: selected, storage: storage)));
                        if (mounted) setState(() {});
                      }),
                if (widget.compact)
                  TextButton.icon(
                      onPressed: () =>
                          setState(() => showActivity = !showActivity),
                      icon: Icon(showActivity
                          ? Icons.expand_less
                          : Icons.insights_outlined),
                      label: Text(showActivity
                          ? 'Hide conversation activity'
                          : 'Conversation activity')),
                if (!widget.compact || showActivity) ...[
                  if (widget.compact)
                    Text(
                        '${progress.week} mission completions in the last 7 days'),
                  Text(progress.answered == 0
                      ? 'Mission accuracy: no completed conversations yet.'
                      : 'Mission first-choice accuracy: ${(100 * progress.correct / progress.answered).round()}% · ${progress.correct}/${progress.answered} replies'),
                  if (records.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Review your conversations',
                        style: Theme.of(context).textTheme.titleMedium),
                    ...records.take(expanded ? records.length : 3).map((r) =>
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Text(r.mission.emoji,
                                style: const TextStyle(fontSize: 28)),
                            title: Text(r.mission.title),
                            subtitle: const Text(
                                'See your replies, corrections and replay the mission'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => MissionPage(
                                          mission: r.mission,
                                          storage: storage)));
                              if (mounted) setState(() {});
                            })),
                  ],
                  if (pending.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('Words from your missions'),
                    Text(
                        '🗺️ ${records.length} missions completed · ${pending.length} review goals open',
                        style: Theme.of(context).textTheme.titleMedium),
                    ...pending.take(expanded ? pending.length : 3).map((r) =>
                        MissionReviewGoal(
                            key: ValueKey(r.attempt['id']),
                            mission: r.mission,
                            attempt: r.attempt,
                            storage: review,
                            onReviewed: () => setState(() {}))),
                    if (pending.length > 3)
                      TextButton(
                          onPressed: () => setState(() => expanded = !expanded),
                          child: Text(expanded
                              ? 'Show fewer goals'
                              : 'Show all mission goals')),
                  ],
                ],
              ]);
        } catch (_) {
          return const Text(
              'Could not open mission goals. Saved progress has not been reset.');
        }
      });
}
