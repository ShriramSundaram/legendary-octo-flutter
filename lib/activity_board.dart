import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/account_store.dart';
import 'data/learning_activities.dart';
import 'activity_lesson_page.dart';

Future<List<ActivityLesson>> loadActivities() async => decodeActivities(
    await rootBundle.loadString('assets/learning_activities_v1.json'));

class ActivityBoard extends StatefulWidget {
  const ActivityBoard(
      {super.key,
      required this.area,
      required this.level,
      this.storage,
      this.load,
      this.compact = false});
  final ActivityArea area;
  final String level;
  final ActivityStorage? storage;
  final Future<List<ActivityLesson>> Function()? load;
  final bool compact;
  @override
  State<ActivityBoard> createState() => _ActivityBoardState();
}

class _ActivityBoardState extends State<ActivityBoard> {
  String? selectedVerb, selectedTense;
  late Future<List<ActivityLesson>> data;
  ActivityStorage? storage;
  @override
  void initState() {
    super.initState();
    try {
      storage =
          widget.storage ?? AccountActivityStorage(AccountStore.current());
    } catch (_) {}
    reload();
  }

  void reload() {
    data = (widget.load ?? loadActivities)();
  }

  Future<void> open(ActivityLesson lesson, String? id) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ActivityLessonPage(
                lesson: lesson, storage: storage!, attemptId: id)));
    if (mounted) setState(() {});
  }

  bool get isTest => widget.area == ActivityArea.sentences;
  String get units => isTest ? 'tests' : 'lessons';
  Future<void> goal(int current) async {
    final value = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${widget.area.label} daily goal',
                          style: Theme.of(context).textTheme.titleLarge),
                      Text(isTest
                          ? 'Each different sentence test completed today counts once.'
                          : 'Each different grammar lesson completed today counts once.'),
                      Wrap(spacing: 8, children: [
                        for (var i = 1; i <= 5; i++)
                          ChoiceChip(
                              label: Text('$i $units'),
                              selected: current == i,
                              onSelected: (_) => Navigator.pop(context, i))
                      ])
                    ]))));
    if (value == null || !mounted) return;
    try {
      await storage!.setGoal(widget.area, value);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save goal. Please retry.')));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<ActivityLesson>>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Could not load learning activities.'),
            TextButton(
                onPressed: () => setState(reload), child: const Text('Retry'))
          ]);
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (storage == null || !storage!.current)
          return const Text('Sign in to save your learning progress.');
        try {
          final attempts = activityAttempts(storage!);
          final progress =
              ActivityProgress(attempts, widget.area, DateTime.now());
          final target = storage!.read()['goals'][widget.area.name] as int;
          var lessons = snapshot.requireData
              .where((l) => l.area == widget.area && l.level == widget.level)
              .toList();
          final verbLessons =
              lessons.where((l) => l.conjugation != null).toList();
          final verbs = {
            for (final l in verbLessons)
              l.conjugation!.infinitive: l.conjugation!.meaning
          };
          final verb = verbs.containsKey(selectedVerb)
              ? selectedVerb
              : verbs.keys.firstOrNull;
          final tenses = {
            for (final l
                in verbLessons.where((l) => l.conjugation!.infinitive == verb))
              l.conjugation!.tense: l.conjugation!
          };
          final tense = tenses.containsKey(selectedTense)
              ? selectedTense
              : tenses.keys.firstOrNull;
          if (verbLessons.isNotEmpty)
            lessons = [
              ...verbLessons
                  .where((l) =>
                      l.conjugation!.infinitive == verb &&
                      l.conjugation!.tense == tense)
                  .toList(),
              if (!widget.compact)
                ...lessons.where((l) => l.conjugation == null)
            ];
          final children = <Widget>[
            Text(
                widget.area == ActivityArea.grammar
                    ? 'Grammar · Explore verbs and forms'
                    : 'Sentence formation · Test yourself',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(isTest
                ? 'Arrange word chips to test what you learned. See corrections and your score.'
                : 'Choose a verb or pattern. Read the rule, then type the missing forms or phrases and compare with the explanation. No test score.'),
            if (verbs.isNotEmpty && !widget.compact) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                  key: ValueKey('verbs:${widget.level}:$verb'),
                  value: verb,
                  isExpanded: true,
                  itemHeight: null,
                  decoration: InputDecoration(
                      labelText:
                          '${widget.level} verbs · ${verbs.length} to explore',
                      border: const OutlineInputBorder()),
                  items: [
                    for (final entry in verbs.entries)
                      DropdownMenuItem(
                          value: entry.key,
                          child: Text('${entry.key} · ${entry.value}',
                              maxLines: 2, overflow: TextOverflow.ellipsis))
                  ],
                  onChanged: (value) => setState(() => selectedVerb = value)),
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final entry in tenses.entries)
                  ChoiceChip(
                      label: Text(
                          '${entry.value.label}${entry.value.extension ? ' ✨' : ''}'),
                      selected: tense == entry.key,
                      onSelected: (_) =>
                          setState(() => selectedTense = entry.key))
              ]),
              if (tenses[tense]?.extension == true)
                const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                        'Optional extension · Explore when ready; not a full CEFR-level requirement.')),
            ],
            const SizedBox(height: 12),
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text('${progress.completedToday} / $target $units today',
                      style: Theme.of(context).textTheme.titleMedium),
                  TextButton.icon(
                      onPressed: () => goal(target),
                      icon: const Icon(Icons.tune),
                      label: const Text('Edit goal'))
                ]),
            LinearProgressIndicator(
                value: (progress.completedToday / target).clamp(0.0, 1.0),
                minHeight: 8),
            const SizedBox(height: 8),
            Text('Daily goal counts $units across all levels.'),
            Text('${progress.completedWeek} $units completed over 7 days'),
            if (isTest && progress.answered > 0)
              Text(
                  '${progress.correct}/${progress.answered} correct in recently active attempts'),
            const SizedBox(height: 16),
            if (lessons.isEmpty)
              const Text('Lessons for this level are being prepared.'),
            for (final lesson in lessons)
              Builder(builder: (context) {
                final saved =
                    attempts.where((a) => a.lesson.id == lesson.id).firstOrNull;
                final unfinished = attempts
                    .where((a) => a.lesson.id == lesson.id && !a.complete)
                    .firstOrNull;
                final selected = unfinished ?? saved;
                return Card(
                    color: widget.area == ActivityArea.grammar
                        ? const Color(0xffeee6fa)
                        : const Color(0xffe1f3f0),
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isTest && lesson.conjugation == null) ...[
                                Text('Grammar pattern practice',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 8),
                                const Text(
                                    'Type the missing word or phrase, check or reveal it, then read the explanation. Guided practice · No test score.'),
                                const SizedBox(height: 12),
                              ],
                              Text(
                                  '${lesson.level} · ${lesson.questions.length} ${isTest ? 'test tasks' : lesson.conjugation != null ? 'personal forms' : 'practice steps'}${lesson.status == 'preview' ? ' · Starter preview' : ''}'),
                              const SizedBox(height: 8),
                              Text(lesson.title,
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 8),
                              Text(lesson.objective),
                              if (unfinished != null &&
                                  unfinished.lesson.version < lesson.version)
                                Text(
                                    'Your earlier saved session has ${unfinished.lesson.questions.length} steps. Finish it first; a new session has ${lesson.questions.length} steps.'),
                              if (selected != null)
                                Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(selected.complete
                                        ? isTest
                                            ? '✓ ${selected.correct}/${selected.answers.length} correct · Review your result'
                                            : '✓ Grammar practice completed · Practise again'
                                        : '${selected.answers.length}/${selected.lesson.questions.length} ${isTest ? 'answers' : 'practice steps'} saved')),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                  onPressed: () => open(lesson, selected?.id),
                                  icon: Icon(selected?.complete == true
                                      ? Icons.insights
                                      : Icons.play_arrow),
                                  label: Text(selected == null
                                      ? isTest
                                          ? 'Start sentence test'
                                          : lesson.conjugation != null
                                              ? 'Explore verb'
                                              : 'Start pattern practice'
                                      : selected.complete
                                          ? isTest
                                              ? 'See test result'
                                              : 'Review lesson'
                                          : isTest
                                              ? 'Continue saved test'
                                              : 'Continue saved lesson'))
                            ])));
              })
          ];
          return widget.compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children)
              : ListView(padding: const EdgeInsets.all(20), children: children);
        } catch (_) {
          return Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
                'Could not open saved learning. Existing progress has not been reset.'),
            TextButton(
                onPressed: () => setState(() {}), child: const Text('Retry'))
          ]);
        }
      });
}
