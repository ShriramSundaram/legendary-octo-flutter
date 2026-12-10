import 'dart:async';
import 'learning_session_navigation.dart';
import 'data/learning_audio.dart';
import 'package:flutter/material.dart';
import 'data/account_store.dart';
import 'data/practice_session.dart';
import 'data/practice_speech.dart';
import 'data/practice_history.dart';
import 'data/test_report.dart';
import 'data/learning_progress.dart';
import 'data/privacy_runtime.dart';
import 'review_session_page.dart';
import 'practice_results.dart';

class PracticePage extends StatefulWidget {
  const PracticePage(
      {super.key,
      required this.cards,
      required this.level,
      this.topic,
      this.limit,
      this.speech,
      this.quickCheck = false,
      this.resumeId,
      this.saveResult});
  final List<PracticeCard> cards;
  final String level;
  final String? topic;
  final Duration? limit;
  final PracticeSpeech? speech;
  final bool quickCheck;
  final String? resumeId;
  final Future<void> Function(Map<String, dynamic>)? saveResult;
  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage>
    with WidgetsBindingObserver {
  late PracticeSession session;
  final _scroll = ScrollController();
  late PracticeSpeech speech;
  Timer? ticker;
  AccountStore? account;
  bool fallback = false, playing = false, saving = false, saved = false;
  String? saveError;
  int generation = 0;
  late String sessionId;
  late DateTime startedAt;
  Map<String, dynamic>? summary;
  final Set<String> textAlternatives = {};
  final Set<String> heard = {};
  bool checkpointing = false, restoreBlocked = false;
  DateTime? completedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    speech = widget.speech ?? GermanPracticeSpeech();
    try {
      account = AccountStore.current();
    } catch (_) {/* No signed-in storage. */}
    _reset();
    if (widget.cards.isNotEmpty && !restoreBlocked && !session.complete)
      unawaited(LearningAudio.instance.play(widget.quickCheck
          ? (session.started ? LearningCue.quickResume : LearningCue.quickIntro)
          : (session.started
              ? LearningCue.testResume
              : LearningCue.testIntro)));
    ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (widget.limit == null ||
          !session.started ||
          session.complete ||
          session.feedback) return;
      if (session.remaining == Duration.zero) {
        unawaited(_change(session.checkTime));
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  void _reset({bool fresh = false}) {
    generation++;
    session = PracticeSession(widget.cards, limit: widget.limit);
    startedAt = DateTime.now().toUtc();
    sessionId = newReviewSessionId();
    completedAt = null;
    summary = null;
    textAlternatives.clear();
    heard.clear();
    fallback = playing = saving = saved = false;
    saveError = null;
    restoreBlocked = false;
    try {
      final checkpoints = account?.get('testCheckpointsV1',
              defaultValue: const <String, dynamic>{}) as Map? ??
          {};
      final history =
          account?.get('practiceSessionsV1', defaultValue: const []) as List? ??
              [];
      final candidates = (fresh ? const <dynamic>[] : checkpoints.values)
          .where((v) =>
              v is Map &&
              (widget.resumeId == null || v['id'] == widget.resumeId) &&
              v['kind'] ==
                  (widget.quickCheck ? 'quickVocabularyCheck' : 'topicTest') &&
              v['level'] == widget.level &&
              v['topic'] == widget.topic &&
              (v['complete'] != true ||
                  !history.any((r) => r['id'] == v['id'])))
          .cast<Map>()
          .toList()
        ..sort((a, b) => ('${a['updatedAt']}').compareTo('${b['updatedAt']}'));
      if (candidates.isNotEmpty) {
        final value = candidates.last;
        session.dispose();
        session = PracticeSession.fromMap(value);
        sessionId = value['id'] as String;
        startedAt = DateTime.parse(value['startedAt']);
        completedAt = DateTime.tryParse('${value['completedAt']}');
        textAlternatives.addAll(
            List<String>.from(value['textAlternatives'] as List? ?? []));
        heard.addAll(List<String>.from(value['heard'] as List? ?? []));
        if (session.complete)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _finish();
          });
      }
    } catch (_) {
      restoreBlocked = true;
      saveError =
          'Could not restore this test. Your saved checkpoint has not been reset.';
    }
    if (!restoreBlocked && !session.complete)
      PrivacyRuntime.event('test_start',
          kind: widget.quickCheck ? 'quickVocabularyCheck' : 'topicTest');
  }

  Future<void> _checkpoint() async {
    final store = account;
    if (store == null) return;
    final checkpoints = Map<String, dynamic>.from(
        store.get('testCheckpointsV1', defaultValue: const <String, dynamic>{})
            as Map);
    checkpoints[sessionId] = {
      ...session.toMap(),
      'id': sessionId,
      'kind': widget.quickCheck ? 'quickVocabularyCheck' : 'topicTest',
      'level': widget.level,
      'topic': widget.topic,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'textAlternatives': textAlternatives.toList(),
      'heard': heard.toList()
    };
    if (checkpoints.length > 1000)
      throw StateError('Test history capacity reached');
    await store.put('testCheckpointsV1', checkpoints);
    store.get('testCheckpointsV1');
  }

  Future<void> _change(VoidCallback action) async {
    if (checkpointing || restoreBlocked) return;
    final previous = session.toMap();
    final wasFeedback = session.feedback;
    setState(() => checkpointing = true);
    try {
      action();
      if (session.complete) completedAt ??= DateTime.now().toUtc();
      await _checkpoint();
      if (!mounted) return;
      setState(() => saveError = null);
    } catch (_) {
      session.dispose();
      session = PracticeSession.fromMap(previous);
      if (mounted)
        setState(() => saveError =
            'Could not save this answer. Your saved place is unchanged. Please retry.');
      return;
    } finally {
      if (mounted) setState(() => checkpointing = false);
    }
    if (!wasFeedback &&
        session.feedback &&
        !session.complete &&
        session.card.mode != PracticeMode.recall) {
      unawaited(LearningAudio.instance.play(
          session.selection == session.card.correctOption
              ? LearningCue.correct
              : LearningCue.wrong));
    }
    _finish();
  }

  void _finish() {
    if (!session.complete || summary != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
    unawaited(LearningAudio.instance.play(LearningCue.complete));
    generation++;
    unawaited(speech.stop());
    summary = {
      'schemaVersion': 1,
      'kind': widget.quickCheck ? 'quickVocabularyCheck' : 'topicTest',
      'id': sessionId,
      'level': widget.level,
      'testedLevels': session.cards
          .map((c) => c.level)
          .where((l) => l.isNotEmpty)
          .toSet()
          .toList(),
      'topic': widget.topic,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': (completedAt ?? DateTime.now().toUtc()).toIso8601String(),
      'correct': session.correct,
      'wrong': session.wrong,
      'unanswered': session.unanswered,
      'remembered': session.remembered,
      'again': session.again,
      'unrated': session.unrated,
      'timedOut': session.timedOut,
      'activeMilliseconds': session.elapsed.inMilliseconds,
      'outcomes': session.outcomes,
      'textAlternativeActivities': textAlternatives.toList(),
    };
    unawaited(_save());
  }

  Future<void> _save() async {
    if (saving || saved || summary == null) return;
    setState(() {
      saving = true;
      saveError = null;
    });
    try {
      if (widget.saveResult != null) {
        await widget.saveResult!(Map.of(summary!));
      } else {
        final store = account;
        if (store == null) throw StateError('No account');
        await PracticeHistory(store).save(summary!);
      }
      if (mounted) setState(() => saved = true);
      PrivacyRuntime.event('test_complete',
          kind: widget.quickCheck ? 'quickVocabularyCheck' : 'topicTest',
          count: session.correct);
    } catch (_) {
      if (mounted)
        setState(
            () => saveError = 'Result could not be saved on this account.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _play() async {
    if (playing) return;
    final token = generation;
    final cardId = session.card.id;
    final answer = session.card.answer;
    setState(() => playing = true);
    final available = await speech.prepare();
    if (!mounted ||
        token != generation ||
        session.complete ||
        session.card.id != cardId) return;
    final ok = available && await speech.speak(answer);
    if (!mounted ||
        token != generation ||
        session.complete ||
        session.card.id != cardId) return;
    setState(() {
      playing = false;
      if (!ok) {
        fallback = true;
        textAlternatives.add(cardId);
      } else {
        heard.add(cardId);
      }
    });
  }

  void _advance(VoidCallback action) {
    unawaited(LearningAudio.instance.play(LearningCue.tap));
    generation++;
    unawaited(speech.stop());
    _change(() {
      fallback = playing = false;
      action();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (session.started && !session.complete && !session.feedback)
        session.clock.start();
    } else {
      session.clock.stop();
      if (session.started && !checkpointing && !restoreBlocked) {
        unawaited(_checkpoint().catchError((Object _) {
          if (mounted)
            setState(() => saveError =
                'The last pause could not be saved. Please retry before leaving.');
        }));
      }
    }
    if (state != AppLifecycleState.resumed) {
      generation++;
      playing = false;
      unawaited(speech.stop());
    } else {
      _change(session.checkTime);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    unawaited(LearningAudio.instance.stop());
    generation++;
    ticker?.cancel();
    session.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(speech.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = <Widget>[];
    if (restoreBlocked) {
      children.addAll([
        Text(saveError!),
        TextButton(
            onPressed: () => setState(_reset),
            child: const Text('Retry saved test'))
      ]);
    } else if (session.complete) {
      children.add(PracticeResults(
        key: ValueKey(sessionId),
        session: session,
        level: widget.level,
        topic: widget.topic,
        quickCheck: widget.quickCheck,
        textAlternatives: textAlternatives,
        saving: saving,
        saved: saved,
        saveError: saveError,
        onRetrySave: () => unawaited(_save()),
        onRetake: () {
          setState(() => _reset(fresh: true));
          unawaited(LearningAudio.instance.play(widget.quickCheck
              ? LearningCue.quickIntro
              : LearningCue.testIntro));
        },
        onDone: () => LearningSessionNavigation.finish(context),
        onPractice: () {
          final suggestedLevel = widget.quickCheck
              ? TestReport(session).suggestedLevel ?? 'B2'
              : widget.level;
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ReviewSessionPage(
                      level: suggestedLevel,
                      topic: widget.quickCheck ? null : widget.topic)));
        },
      ));
    } else if (!session.started) {
      final modes = widget.cards.map((c) => c.mode).toSet();
      children.addAll([
        Text(
            widget.quickCheck
                ? 'Quick vocabulary check'
                : widget.topic ?? 'Topic test',
            style: theme.textTheme.headlineMedium),
        Text(widget.quickCheck
            ? '3 sampled questions per level • A1–B2'
            : 'Selected level: ${widget.level}'),
        Text('${widget.cards.length} activities'),
        const Text('TEST · Answer the questions, then review your result.'),
        Text(modes
            .map((m) => m == PracticeMode.recognition
                ? 'Meaning recognition'
                : m == PracticeMode.listening
                    ? 'Listening'
                    : 'Recall')
            .join(' • ')),
        const Text(
            'Check what you know. Read the answer explanation before continuing. Use Start practice to learn and recall words.'),
        const Text(
            'Finish the questions to see your summary. You can leave midway and continue from Saved sessions.'),
        if (widget.limit != null)
          const Text(
              'The timer pauses while you read feedback or leave the app. Saved tests resume with their remaining time.'),
        FilledButton(
            onPressed: widget.cards.isEmpty
                ? null
                : () => _change(() {
                      unawaited(LearningAudio.instance.play(LearningCue.tap));
                      startedAt = DateTime.now().toUtc();
                      session.start();
                    }),
            child: const Text('Start')),
      ]);
    } else {
      final card = session.card;
      final listening = card.mode == PracticeMode.listening;
      final recall = card.mode == PracticeMode.recall;
      final remaining = session.remaining;
      children.addAll([
        Text(
            'Question ${session.index + 1} of ${session.cards.length} • ${card.level.isEmpty ? widget.level : card.level} • ${listening ? 'Listening' : 'Meaning recognition'}'),
        LinearProgressIndicator(value: session.index / session.cards.length),
        if (remaining != null)
          Text(
              'Time: ${remaining.inSeconds ~/ 60}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}${session.feedback ? ' (paused)' : ''}'),
        if (listening && !session.feedback) ...[
          const Text('Listen, then select the German word.'),
          OutlinedButton.icon(
              onPressed: playing ? null : _play,
              icon: const Icon(Icons.volume_up),
              label: Text(playing ? 'Playing…' : 'Play / replay German')),
          TextButton(
              onPressed: () {
                unawaited(speech.stop());
                generation++;
                setState(() {
                  fallback = true;
                  textAlternatives.add(card.id);
                  playing = false;
                });
              },
              child: const Text('Use text question')),
          if (fallback)
            const Text(
                'Text alternative • Audio may be unavailable. Answer the meaning question below.'),
        ],
        if (!listening || fallback || session.feedback)
          Text(card.prompt, style: theme.textTheme.headlineSmall),
        if (!recall)
          ...card.options.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: OutlinedButton(
                    onPressed: session.feedback
                        ? null
                        : () {
                            if (!playing)
                              unawaited(
                                  LearningAudio.instance.play(LearningCue.tap));
                            _change(() => session.select(entry.key));
                          },
                    style: OutlinedButton.styleFrom(
                        backgroundColor: session.selection == entry.key
                            ? theme.colorScheme.secondaryContainer
                            : null),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(entry.value))),
              )),
        if (!session.feedback)
          FilledButton(
              onPressed: recall
                  ? () => _change(session.reveal)
                  : session.selection == null ||
                          (listening && !fallback && !heard.contains(card.id))
                      ? null
                      : () {
                          unawaited(speech.stop());
                          generation++;
                          _change(session.submit);
                        },
              child: Text(recall ? 'Reveal meaning' : 'Check answer')),
        if (session.feedback) ...[
          if (!recall)
            Text(
                session.selection == card.correctOption
                    ? 'Correct'
                    : 'Keep practising',
                style: theme.textTheme.titleLarge),
          Text('Correct response: ${card.answer}',
              style: theme.textTheme.titleLarge),
          Text(card.explanation),
          if (recall)
            Wrap(spacing: 12, children: [
              OutlinedButton(
                  onPressed: () => _advance(() => session.rate(false)),
                  child: const Text('Again')),
              FilledButton(
                  onPressed: () => _advance(() => session.rate(true)),
                  child: const Text('Remembered')),
            ])
          else
            FilledButton(
                onPressed: () => _advance(session.next),
                child: Text(session.index == session.cards.length - 1
                    ? 'Finish'
                    : 'Continue')),
        ],
      ]);
    }
    if (saveError != null && !session.complete && !restoreBlocked)
      children.insert(0,
          Text(saveError!, style: TextStyle(color: theme.colorScheme.error)));
    return PopScope(
        canPop: !checkpointing,
        child: Scaffold(
            backgroundColor: session.complete
                ? Color.alphaBlend(theme.colorScheme.primary.withAlpha(8),
                    theme.colorScheme.surface)
                : null,
            appBar: AppBar(
                title: Text(widget.quickCheck
                    ? 'Quick vocabulary check'
                    : 'Topic test')),
            body: AbsorbPointer(
                absorbing: checkpointing,
                child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(24),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: children
                                    .expand(
                                        (w) => [w, const SizedBox(height: 16)])
                                    .toList())))))));
  }
}
