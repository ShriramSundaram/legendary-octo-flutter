import 'activity_board.dart';
import 'learning_area_selector.dart';
import 'data/learning_activities.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'data/learning_catalog_loader.dart';
import 'mission_goals_panel.dart';
import 'data/account_store.dart';
import 'data/missions.dart';
import 'data/content_catalog.dart';
import 'data/learning_progress.dart';
import 'data/review_controller.dart';
import 'data/review_store.dart';
import 'review_session_page.dart';
import 'saved_learning_page.dart';
import 'learning_home_actions.dart';
import 'learning_hub_page.dart';
import 'activity_lesson_page.dart';
import 'mission_page.dart';
import 'package:flutter/services.dart';
import 'word_reminder.dart';

final learningProgressRoutes = RouteObserver<ModalRoute<dynamic>>();

class LearningProgressPanel extends StatefulWidget {
  const LearningProgressPanel(
      {super.key,
      this.level = 'A1',
      this.storage,
      this.loadCatalog,
      this.loadHistory,
      this.loadMissions,
      this.loadActivities,
      this.clock,
      this.account,
      this.compact = false,
      this.guidedHome = false,
      this.showReviewAction = true});
  final String level;
  final ReviewStorage? storage;
  final Future<ContentCatalog> Function()? loadCatalog;
  final List<dynamic> Function()? loadHistory;
  final Future<List<Mission>> Function()? loadMissions;
  final Future<List<ActivityLesson>> Function()? loadActivities;
  final DateTime Function()? clock;
  final AccountStore? account;
  final bool compact, showReviewAction;
  final bool guidedHome;
  @override
  State<LearningProgressPanel> createState() => _LearningProgressPanelState();
}

class _LearningProgressPanelState extends State<LearningProgressPanel>
    with WidgetsBindingObserver, RouteAware {
  ModalRoute<dynamic>? route;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ModalRoute.of(context);
    if (next != route) {
      learningProgressRoutes.unsubscribe(this);
      route = next;
      if (next != null) learningProgressRoutes.subscribe(this, next);
    }
  }

  @override
  void didPopNext() {
    _load();
  }

  ReviewController? controller;
  ReviewStorage? storage;
  AccountStore? account;
  ContentCatalog? catalog;
  QuizAccuracy accuracy = const QuizAccuracy(0, 0);
  String? error;
  bool details = false, saving = false;
  bool explore = false;
  bool otherActivityCompletedToday = false;
  LearningArea area = LearningArea.words;
  int generation = 0;
  Timer? timer;
  DateTime get now => (widget.clock?.call() ?? DateTime.now()).toLocal();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    try {
      account = widget.account ?? AccountStore.current();
    } catch (_) {}
    storage = widget.storage ??
        (account == null ? null : AccountReviewStorage(account!));
    _load();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => _load());
  }

  @override
  void didUpdateWidget(covariant LearningProgressPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.level != oldWidget.level) _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    generation++;
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    learningProgressRoutes.unsubscribe(this);
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++generation;
    try {
      if (storage == null) throw StateError('No account');
      final ContentCatalog content;
      final cached = catalog;
      if (cached != null) {
        content = cached;
      } else {
        content = await (widget.loadCatalog?.call() ??
            loadLearningCatalog(includeDrafts: kDebugMode));
      }
      final next = ReviewController(content, storage!,
          clock: widget.clock, previewDrafts: kDebugMode);
      final history = widget.loadHistory?.call() ??
          (account?.get('practiceSessionsV1', defaultValue: const [])
                  as List? ??
              []);
      final nextAccuracy = QuizAccuracy.recent(history, now);
      final day = learningDay(now);
      bool completedToday(Map record) {
        final at = DateTime.tryParse('${record['completedAt']}');
        return at != null &&
            (record['completedDay'] ?? learningDay(at.toLocal())) == day;
      }

      var otherCompleted = history.whereType<Map>().any(completedToday);
      if (account != null) {
        // A damaged optional activity ledger must not block word practice.
        try {
          otherCompleted |= activityAttempts(AccountActivityStorage(account!))
              .any((a) => a.complete && a.completedDay == day);
        } catch (_) {}
        try {
          final missions = account!.get('missionSessionsV1') as Map?;
          otherCompleted |= (missions?['attempts'] as Map? ?? {})
              .values
              .whereType<Map>()
              .any(completedToday);
        } catch (_) {}
      }
      if (!mounted || request != generation) return;
      setState(() {
        catalog = content;
        controller = next;
        accuracy = nextAccuracy;
        otherActivityCompletedToday = otherCompleted;
        error = null;
      });
    } catch (_) {
      if (mounted && request == generation)
        setState(() {
          controller = null;
          error = storage == null
              ? 'Sign in to see your daily progress.'
              : 'Could not open progress. Saved practice has not been reset.';
        });
    }
  }

  Future<void> _goal() async {
    final selected = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your daily rhythm',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      const Text(
                          'A small goal you can enjoy. Every honest recall answer counts.'),
                      const SizedBox(height: 16),
                      Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [5, 10, 15, 20]
                              .map((value) => ChoiceChip(
                                  label: Text('$value reviews'),
                                  selected: controller!.progress.goal == value,
                                  onSelected: (_) =>
                                      Navigator.pop(context, value)))
                              .toList())
                    ]))));
    if (selected == null || !mounted) return;
    setState(() => saving = true);
    try {
      await controller!.setDailyGoal(selected);
      await _load();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save your daily goal. Please retry.')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String get reviewLevel {
    final c = controller!;
    if (c.canResume) return c.session!.level;
    if (c.dueCount(widget.level, null) > 0) return widget.level;
    for (final level in contentLevels) {
      if (c.dueCount(level, null) > 0) return level;
    }
    if (c.newCount(widget.level, null) > 0) return widget.level;
    return contentLevels.firstWhere((l) => c.newCount(l, null) > 0,
        orElse: () => widget.level);
  }

  Future<void> _review() async {
    final level = reviewLevel;
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReviewSessionPage(
            level: level,
            storage: storage,
            autoStart: widget.guidedHome,
            clock: widget.clock,
            loadCatalog: () async => catalog!)));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) {
      if (widget.guidedHome) return _guidedDashboard(null);
      return Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: error == null
                  ? const LinearProgressIndicator()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Text(error!),
                          if (storage != null)
                            TextButton(
                                onPressed: _load,
                                child: const Text('Retry progress'))
                        ])));
    }
    final today = c.progress.on(now);
    final goal = c.progress.goal;
    final due = contentLevels.fold<int>(0, (n, l) => n + c.dueCount(l, null));
    final theme = Theme.of(context);
    final complete = today.reviews >= goal;
    final goalsPanel = Container(
        padding: EdgeInsets.all(widget.compact ? 16 : 20),
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xfff0eaff), Color(0xfffaf8ff)]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xffded2f7))),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Learning goals',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (account != null && !widget.compact) ...[
            LearningAreaSelector(
                selected: area,
                goals: true,
                onChanged: (value) => setState(() => area = value)),
            const SizedBox(height: 8),
          ],
          if ((area == LearningArea.grammar ||
                  area == LearningArea.sentences) &&
              account != null &&
              !widget.compact)
            ActivityBoard(
                key: ValueKey('activity-goals:${area.name}:$generation'),
                area: area == LearningArea.grammar
                    ? ActivityArea.grammar
                    : ActivityArea.sentences,
                level: widget.level,
                storage: AccountActivityStorage(account!),
                compact: true)
          else if (area == LearningArea.missions &&
              account != null &&
              !widget.compact)
            MissionGoalsPanel(
                key: ValueKey('mission-goals:$generation'),
                account: account!,
                loadMissions: widget.loadMissions,
                compact: true)
          else ...[
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                      complete
                          ? '🌟 Daily word goal reached'
                          : 'Your word goal',
                      style: theme.textTheme.titleMedium),
                  TextButton.icon(
                      onPressed: saving ? null : _goal,
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text('Edit goal'))
                ]),
            const SizedBox(height: 8),
            Text('${today.reviews} / $goal word reviews today',
                style: theme.textTheme.headlineSmall?.copyWith(
                    color: const Color(0xff4939a5),
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                    minHeight: 10,
                    color: const Color(0xff7452c5),
                    backgroundColor: const Color(0xffe1d6f4),
                    value: (today.reviews / goal).clamp(0.0, 1.0),
                    semanticsLabel: 'Daily review goal',
                    semanticsValue: '${today.reviews} of $goal reviews')),
            const SizedBox(height: 8),
            Text('$due words due', style: theme.textTheme.bodySmall),
            if (widget.showReviewAction && !widget.guidedHome) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                  onPressed: _review,
                  icon: Icon(c.canResume
                      ? Icons.play_arrow_rounded
                      : Icons.school_outlined),
                  label: Text(
                      c.canResume ? 'Continue saved session' : 'Start review'))
            ],
            TextButton.icon(
                onPressed: () => setState(() => details = !details),
                icon:
                    Icon(details ? Icons.expand_less : Icons.insights_outlined),
                label: Text(details ? 'Hide activity' : 'Your last 7 days')),
            if (details) ...[
              const Divider(),
              const SizedBox(height: 8),
              Text('A week of small steps', style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              _week(c.progress, now),
              const SizedBox(height: 16),
              Text(
                  'Today’s recall: ${today.remembered} Remembered · ${today.again} Again'),
              const Text('Recall ratings are your own assessment.'),
              Text('${today.sessions} practice sessions completed today'),
              const SizedBox(height: 12),
              Text(accuracy.answered == 0
                  ? 'Quiz accuracy: no answered test questions in the last 7 days yet.'
                  : 'Quiz accuracy: ${(100 * accuracy.correct / accuracy.answered).round()}% · ${accuracy.correct}/${accuracy.answered} answered questions correct'),
              const SizedBox(height: 8),
              Text(
                  'Quiz accuracy uses saved results from the last 7 days, up to 50 tests.',
                  style: theme.textTheme.bodySmall),
              Text(
                  'Word recall and scored tests are counted separately. Check the cloud status before switching devices.',
                  style: theme.textTheme.bodySmall),
            ],
          ],
        ]));
    if (!widget.guidedHome) return goalsPanel;
    return _guidedDashboard(goalsPanel);
  }

  ActivityAttempt? _resumeActivity(ActivityArea target) {
    if (account == null) return null;
    try {
      final saved = activityAttempts(AccountActivityStorage(account!))
          .where((a) => a.lesson.area == target && !a.complete)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return saved.firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _resumeMission() {
    if (account == null) return null;
    try {
      final ledger = account!.get('missionSessionsV1') as Map?;
      final latest = ledger?['latest'] as Map? ?? {};
      final store = AccountMissionStorage(account!);
      for (final id in latest.keys.toList().reversed) {
        final saved = store.read(id as String);
        if (saved != null &&
            saved['completedAt'] == null &&
            saved['position'] is int &&
            contentLevels.contains(saved['level'])) return saved;
      }
    } catch (_) {/* The destination exposes errors without resetting data. */}
    return null;
  }

  Future<void> _openPractice(LearningArea target) async {
    final captured = account;
    try {
      final activityArea = target == LearningArea.grammar
          ? ActivityArea.grammar
          : ActivityArea.sentences;
      final resume =
          (target == LearningArea.grammar || target == LearningArea.sentences)
              ? _resumeActivity(activityArea)
              : null;
      if (resume != null && captured != null) {
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => ActivityLessonPage(
                lesson: resume.lesson,
                storage: AccountActivityStorage(captured),
                attemptId: resume.id)));
      } else {
        final saved = target == LearningArea.missions ? _resumeMission() : null;
        if (saved != null && captured != null) {
          final definitions = await (widget.loadMissions?.call() ??
              Future.wait([
                rootBundle.loadString('assets/missions_catalog_v1.json'),
                rootBundle.loadString('assets/missions_archive_v1.json'),
              ]).then((sources) => [
                    ...decodeMissions(sources[0], preview: kDebugMode),
                    ...decodeMissions(sources[1],
                        preview: kDebugMode, archive: true),
                  ]));
          final mission = definitions.firstWhere((m) =>
              m.id == saved['missionId'] &&
              m.version == saved['contentVersion']);
          MissionController.validateSnapshot(mission, saved);
          if (!mounted || AccountStore.activeUid != captured.uid) return;
          await Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => MissionPage(
                  resumeImmediately: true,
                  mission: mission,
                  storage: AccountMissionStorage(captured))));
        } else {
          await Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => LearningHubPage(
                  initialArea: target,
                  initialLevel: widget.level,
                  focused: true,
                  loadMissions: widget.loadMissions,
                  loadActivities: widget.loadActivities,
                  activityStorage: captured == null
                      ? null
                      : AccountActivityStorage(captured),
                  missionStorage: captured == null
                      ? null
                      : AccountMissionStorage(captured))));
        }
      }
      if (mounted) await _load();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Could not open this activity. Your saved progress has not been reset.')));
    }
  }

  Widget _guidedDashboard(Widget? goalsPanel) {
    final c = controller;
    final today = c?.progress.on(now);
    final grammar = _resumeActivity(ActivityArea.grammar);
    final sentences = _resumeActivity(ActivityArea.sentences);
    final mission = _resumeMission();
    final wordsAvailable = c != null &&
        (c.canResume ||
            contentLevels.any(
                (l) => c.dueCount(l, null) > 0 || c.newCount(l, null) > 0));
    String activityStatus(ActivityAttempt? saved) => saved == null
        ? widget.level
        : '${saved.lesson.level} · ${saved.answers.length}/${saved.lesson.questions.length} steps saved';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LearningHomeActions(
          completedToday:
              (today?.sessions ?? 0) > 0 || otherActivityCompletedToday,
          actions: [
            LearningHomeAction(
                id: 'words',
                title: 'Practise words',
                instruction: 'See a German word. Reveal its meaning.',
                secondaryLabel: 'Word reminder',
                onSecondaryPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => ReminderWordPickerPage(
                            initialLevel: widget.level))),
                button: c == null && error != null
                    ? 'Retry words'
                    : c?.canResume == true
                        ? 'Continue words'
                        : 'Start words',
                icon: Icons.style_outlined,
                color: const Color(0xff6744a4),
                status: c == null
                    ? error == null
                        ? 'Loading words…'
                        : 'Words unavailable. Tap Retry.'
                    : c.canResume
                        ? '${c.session!.level} · ${c.session!.position}/${c.session!.ids.length} words saved'
                        : wordsAvailable
                            ? '$reviewLevel · Up to 10 words'
                            : 'No words available right now',
                progress: c?.canResume == true
                    ? c!.session!.position / c.session!.ids.length
                    : null,
                onPressed: c == null
                    ? error == null
                        ? null
                        : _load
                    : wordsAvailable
                        ? _review
                        : null),
            LearningHomeAction(
                id: 'grammar',
                title: 'Practise grammar',
                instruction: 'Fill in the missing word or verb.',
                button:
                    grammar == null ? 'Choose a lesson' : 'Continue grammar',
                icon: Icons.extension_outlined,
                color: const Color(0xff146b66),
                status: activityStatus(grammar),
                progress: grammar == null
                    ? null
                    : grammar.answers.length / grammar.lesson.questions.length,
                onPressed: () => _openPractice(LearningArea.grammar)),
            LearningHomeAction(
                id: 'sentences',
                title: 'Build sentences',
                instruction: 'Put the words in the right order.',
                button:
                    sentences == null ? 'Choose a test' : 'Continue sentences',
                icon: Icons.view_comfy_alt_outlined,
                color: const Color(0xff355b9c),
                status: activityStatus(sentences),
                progress: sentences == null
                    ? null
                    : sentences.answers.length /
                        sentences.lesson.questions.length,
                onPressed: () => _openPractice(LearningArea.sentences)),
            LearningHomeAction(
                id: 'missions',
                title: 'Try a conversation',
                instruction: 'Listen or read. Choose your reply.',
                button: mission == null
                    ? 'Choose a mission'
                    : 'Continue conversation',
                icon: Icons.forum_outlined,
                color: const Color(0xff9b4a35),
                status: mission == null
                    ? widget.level
                    : '${mission['level']} · ${mission['position']} steps saved',
                onPressed: () => _openPractice(LearningArea.missions)),
          ]),
      if (account != null)
        TextButton.icon(
            onPressed: () async {
              await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SavedLearningPage()));
              if (mounted) await _load();
            },
            icon: const Icon(Icons.history_rounded),
            label: const Text('Saved sessions')),
      if (goalsPanel != null)
        TextButton.icon(
            onPressed: () => setState(() => explore = !explore),
            icon: Icon(explore ? Icons.expand_less : Icons.insights_outlined),
            label: Text(
                explore ? 'Hide progress & goals' : 'View progress & goals')),
      if (explore && goalsPanel != null) goalsPanel,
    ]);
  }

  Widget _week(LearningProgress progress, DateTime local) {
    final dates = List.generate(
        7, (i) => DateTime(local.year, local.month, local.day - 6 + i));
    final maxReviews = dates.fold<int>(
        1, (n, d) => progress.on(d).reviews > n ? progress.on(d).reviews : n);
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: dates.map((date) {
          final count = progress.on(date).reviews;
          return Expanded(
              child: Semantics(
                  label: '${learningDay(date)}: $count reviews',
                  child: ExcludeSemantics(
                      child: Column(children: [
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('$count',
                            style: const TextStyle(fontSize: 12))),
                    const SizedBox(height: 6),
                    SizedBox(
                        height: 56,
                        child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                                width: 16,
                                height: count == 0
                                    ? 4
                                    : 8 + 48 * count / maxReviews,
                                decoration: BoxDecoration(
                                    color: count == 0
                                        ? const Color(0xffded5ef)
                                        : const Color(0xff8b65cc),
                                    borderRadius: BorderRadius.circular(8))))),
                    const SizedBox(height: 6),
                    Text(names[date.weekday - 1],
                        style: const TextStyle(fontSize: 12))
                  ]))));
        }).toList());
  }
}
