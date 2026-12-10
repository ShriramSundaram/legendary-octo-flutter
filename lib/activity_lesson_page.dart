import 'dart:async';
import 'dart:math';
import 'learning_session_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/learning_activities.dart';
import 'data/learning_audio.dart';
import 'data/practice_speech.dart';
import 'data/verb_english.dart';

class ActivityLessonPage extends StatefulWidget {
  const ActivityLessonPage(
      {super.key,
      required this.lesson,
      required this.storage,
      this.attemptId,
      this.speech});
  final ActivityLesson lesson;
  final ActivityStorage storage;
  final String? attemptId;
  final PracticeSpeech? speech;
  @override
  State<ActivityLessonPage> createState() => _ActivityLessonPageState();
}

class _ActivityLessonPageState extends State<ActivityLessonPage>
    with WidgetsBindingObserver {
  ActivityAttempt? attempt;
  int? choice;
  List<int> order = [];
  bool busy = false, feedback = false, results = false, playing = false;
  String? error;
  ActivityQuestion? lastQuestion;
  Map<String, dynamic>? lastAnswer;
  final typedForm = TextEditingController();
  final pageScroll = ScrollController();
  bool formRevealed = false, formCorrect = false;
  static const _meaningPrefix = 'Complete the sentence to mean:';
  Map<String, ActivityQuestion> _meaningQuestions = {};
  late final speech = widget.speech ?? GermanPracticeSpeech();
  bool get isTest => lesson.area == ActivityArea.sentences;
  ActivityLesson get lesson => attempt?.lesson ?? widget.lesson;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    if (attempt != null && !results && error == null)
      unawaited(LearningAudio.instance.play(
          isTest ? LearningCue.sentenceResume : LearningCue.grammarResume));
    unawaited(_loadMeaningHints());
  }

  Future<void> _loadMeaningHints() async {
    if (isTest || widget.lesson.conjugation != null) return;
    _meaningQuestions = {for (final q in widget.lesson.questions) q.id: q};
    if (widget.lesson.questions.every((q) => q.hint.startsWith(_meaningPrefix)))
      return;
    try {
      final current = decodeActivities(
              await rootBundle.loadString('assets/learning_activities_v1.json'))
          .where((l) => l.id == widget.lesson.id)
          .firstOrNull;
      if (mounted && current != null)
        setState(() {
          _meaningQuestions = {for (final q in current.questions) q.id: q};
        });
    } catch (failure) {
      assert(() {
        debugPrint(
            'Grammar meaning reference unavailable: ${failure.runtimeType}');
        return true;
      }());
      // Keep frozen progress intact. A saved exercise without a clear meaning
      // can be revealed for review, but cannot reject an open-ended answer.
    }
  }

  String _meaningInstruction(ActivityQuestion question) {
    if (question.hint.startsWith(_meaningPrefix)) return question.hint;
    final current = _meaningQuestions[question.id];
    return current != null &&
            current.hint.startsWith(_meaningPrefix) &&
            current.answer == question.answer &&
            current.workedExample == question.workedExample
        ? current.hint
        : '';
  }

  void _load() {
    try {
      if (!widget.storage.current) throw StateError('Account changed');
      final candidates = activityAttempts(widget.storage)
          .where((a) => widget.attemptId != null
              ? a.id == widget.attemptId
              : !a.complete && a.lesson.id == widget.lesson.id)
          .toList();
      if (widget.attemptId != null && candidates.isEmpty)
        throw StateError('Saved attempt missing');
      attempt = candidates.firstOrNull;
      results = attempt?.complete == true;
      feedback = false;
      choice = null;
      order = [];
      typedForm.clear();
      formRevealed = formCorrect = false;
      error = null;
      if (attempt != null && !attempt!.complete) {
        final draft = widget.storage.readDraft(attempt!.id);
        if (draft != null &&
            draft['position'] == attempt!.answers.length &&
            draft['questionId'] == attempt!.current.id) {
          final typed = draft['typedForm'];
          if (typed != null && (typed is! String || typed.length > 200))
            throw const FormatException('Invalid grammar draft');
          typedForm.text = typed as String? ?? '';
          choice = draft['choice'] as int?;
          order = List<int>.from(draft['order'] as List? ?? []);
          final q = attempt!.current;
          if (q.ordering) {
            if (choice != null ||
                order.toSet().length != order.length ||
                order.any((i) => i < 0 || i >= q.tokens.length))
              throw const FormatException('Invalid saved draft');
          } else if (order.isNotEmpty ||
              (choice != null && (choice! < 0 || choice! >= q.choices.length)))
            throw const FormatException('Invalid saved draft');
        }
      }
    } catch (_) {
      attempt = null;
      choice = null;
      order = [];
      results = feedback = false;
      error =
          'Could not open this saved activity. Existing progress has not been reset.';
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(speech.stop());
      unawaited(LearningAudio.instance.stop());
    } else if (mounted) setState(() {});
  }

  @override
  void dispose() {
    typedForm.dispose();
    pageScroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(speech.stop());
    unawaited(LearningAudio.instance.stop());
    super.dispose();
  }

  Future<void> _start({bool repeat = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final next = ActivityAttempt.start(widget.lesson, DateTime.now());
      await widget.storage.start(next);
      if (!mounted) return;
      setState(() {
        attempt = next;
        choice = null;
        order = [];
        feedback = results = false;
        error = null;
      });
      _scrollTop();
      unawaited(LearningAudio.instance
          .play(isTest ? LearningCue.sentenceIntro : LearningCue.grammarIntro));
    } catch (_) {
      if (mounted)
        setState(() => error =
            'Could not start practice. Your saved sessions are unchanged.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _draft(int? selected, List<int> arranged) async {
    if (busy || attempt == null) return;
    setState(() => busy = true);
    try {
      await widget.storage.saveDraft(attempt!.id, {
        'position': attempt!.answers.length,
        'questionId': attempt!.current.id,
        if (selected != null) 'choice': selected,
        'order': arranged
      });
      if (mounted)
        setState(() {
          choice = selected;
          order = List.from(arranged);
          error = null;
        });
    } catch (_) {
      if (mounted)
        setState(() => error =
            'Could not save your selection on this device. Please retry.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _check() async {
    if (busy || attempt == null || attempt!.complete) return;
    final previous = attempt!, q = previous.current;
    setState(() => busy = true);
    try {
      final next = await widget.storage.submit(
          previous.id, previous.answers.length, DateTime.now(),
          choice: isTest ? choice : q.correctOption, order: order);
      if (!mounted) return;
      final answer = next.answers[previous.answers.length];
      setState(() {
        attempt = next;
        lastQuestion = q;
        lastAnswer = answer;
        feedback = true;
        error = null;
      });
      unawaited(
          widget.storage.saveDraft(next.id, null).catchError((Object _) {}));
      if (isTest)
        unawaited(LearningAudio.instance.play(answer['correct'] == true
            ? LearningCue.correct
            : LearningCue.wrong));
    } catch (_) {
      if (mounted)
        setState(() => error =
            'Could not save this answer, or the session changed on another device. Reopen the saved activity to check your place.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _next() {
    setState(() {
      feedback = false;
      choice = null;
      order = [];
      typedForm.clear();
      formRevealed = formCorrect = false;
      results = attempt!.complete;
    });
    _scrollTop();
    if (results) unawaited(LearningAudio.instance.play(LearningCue.complete));
  }

  void _scrollTop() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && pageScroll.hasClients) pageScroll.jumpTo(0);
      });

  Future<void> _listen(String text) async {
    if (playing) return;
    setState(() => playing = true);
    final ready = await speech.prepare();
    final ok = ready && mounted && await speech.speak(text);
    if (mounted)
      setState(() {
        playing = false;
        if (!ok) error = 'Pronunciation is not available on this device.';
      });
  }

  Widget _rule() => Card(
      color: const Color(0xffeee6fa),
      elevation: 0,
      child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('The pattern', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(lesson.rule),
            if (lesson.conjugation == null) ...[
              const SizedBox(height: 8),
              const Text(
                  'Read or listen to see how the pattern works. Then start the practice below and fill in the missing parts yourself.'),
            ],
            ...lesson.examples.map((e) => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e['de']!,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(lesson.conjugation == null
                          ? e['en']!
                          : englishVerbForm(lesson.conjugation!,
                                  e['de']!.split(' ').first) ??
                              e['en']!),
                      TextButton.icon(
                          onPressed: playing ? null : () => _listen(e['de']!),
                          icon: const Icon(Icons.volume_up_outlined),
                          label: const Text('Listen'))
                    ]))),
          ])));

  Widget _conjugation() {
    final verb = lesson.conjugation!;
    return Card(
        color: const Color(0xffe1f3f0),
        elevation: 0,
        child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${verb.infinitive} · ${verb.meaning}',
                      style: Theme.of(context).textTheme.titleLarge),
                  Text(verb.label),
                  if (verb.extension)
                    const Text('Optional extension · Explore when ready'),
                  const SizedBox(height: 12),
                  for (final row in verb.forms)
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(
                                        '${row['person']} ${row['form']}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold))),
                                IconButton(
                                    tooltip:
                                        'Listen: ${row['person']} ${row['form']}',
                                    onPressed: playing
                                        ? null
                                        : () => _listen(
                                            '${row['person'] == 'er / sie / es' ? 'er' : row['person']} ${row['form']}'),
                                    icon: const Icon(Icons.volume_up_outlined,
                                        size: 20)),
                              ]),
                              if (englishVerbForm(verb, row['person']!)
                                  case final String english)
                                Text('English: $english'),
                            ])),
                ])));
  }

  void _saveTyped(String value) {
    final saved = attempt!;
    unawaited(widget.storage.saveDraft(saved.id, {
      'position': saved.answers.length,
      'questionId': saved.current.id,
      'typedForm': value,
      'order': <int>[]
    }).catchError((Object _) {
      if (mounted)
        setState(() =>
            error = 'Could not save this draft on the device. Please retry.');
    }));
    setState(() {
      formRevealed = false;
    });
  }

  void _checkPracticeAnswer() {
    FocusScope.of(context).unfocus();
    final answer = attempt!.current.answer;
    setState(() {
      formRevealed = true;
      formCorrect =
          typedForm.text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase() ==
              answer.toLowerCase();
    });
    unawaited(LearningAudio.instance.play(formCorrect
        ? LearningCue.correct
        : lesson.conjugation != null
            ? LearningCue.wrong
            : LearningCue.tap));
  }

  List<Widget> _guidedPractice() {
    final a = attempt!, q = a.current;
    final verb = lesson.conjugation != null;
    final meaningInstruction = verb ? '' : _meaningInstruction(q);
    final english = verb
        ? englishVerbForm(
            lesson.conjugation!, q.prompt.split('___').first.trim())
        : null;
    return [
      Text(
          '${verb ? 'Practise form' : 'Practice step'} ${a.answers.length + 1} of ${lesson.questions.length} · No test score'),
      const SizedBox(height: 8),
      LinearProgressIndicator(
          value: a.answers.length / lesson.questions.length),
      const SizedBox(height: 20),
      if (!verb) ...[
        Text(
            meaningInstruction.isEmpty
                ? 'This saved exercise has no meaning instruction. Reveal its example to review it, or start a new practice session.'
                : meaningInstruction,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
      ],
      Text(q.prompt.replaceFirst(RegExp(r'^Choose [^:]+:\s*'), ''),
          style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(verb
          ? 'Complete the verb form for this person.'
          : 'Your turn: type the missing word or phrase. Use the rule below if you need help.'),
      const SizedBox(height: 16),
      TextField(
          controller: typedForm,
          maxLength: 200,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !busy,
          onChanged: _saveTyped,
          decoration: InputDecoration(
              labelText: verb ? 'Verb form' : 'Missing word or phrase',
              hintText: verb ? 'Type the verb form' : 'Complete the blank',
              border: const OutlineInputBorder())),
      Wrap(spacing: 8, children: [
        FilledButton(
            onPressed: busy ||
                    typedForm.text.trim().isEmpty ||
                    (!verb && meaningInstruction.isEmpty)
                ? null
                : _checkPracticeAnswer,
            child: Text(verb ? 'Check form' : 'Check my phrase')),
        TextButton(
            onPressed: busy
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      formRevealed = true;
                      formCorrect = false;
                    });
                  },
            child: Text(verb ? 'Show form' : 'Show the missing part')),
      ]),
      if (formRevealed) ...[
        const SizedBox(height: 12),
        Card(
            color:
                formCorrect ? const Color(0xffe3f3e9) : const Color(0xffeee6fa),
            elevation: 0,
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          formCorrect
                              ? verb
                                  ? '✓ That’s the form!'
                                  : '✓ Matches this exercise'
                              : verb
                                  ? 'Compare and try it again'
                                  : 'Example for the requested meaning',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(q.workedExample,
                          style: Theme.of(context).textTheme.titleLarge),
                      if (verb) ...[
                        const SizedBox(height: 6),
                        Text(
                            english == null
                                ? 'English form unavailable for this saved verb.'
                                : 'English: $english',
                            key: const Key('verb-english-answer'),
                            style: Theme.of(context).textTheme.titleMedium),
                      ],
                      Text(q.explanation),
                      if (!verb && !formCorrect) ...[
                        const SizedBox(height: 8),
                        const Text(
                            'Your wording may still be valid German. This exercise compares with the example answer shown here.'),
                      ],
                      const SizedBox(height: 8),
                      const Text(
                          'Read the complete sentence, or listen and say it aloud. You can change your answer and check again before continuing.'),
                      TextButton.icon(
                          onPressed:
                              playing ? null : () => _listen(q.workedExample),
                          icon: const Icon(Icons.volume_up_outlined),
                          label: const Text('Listen to complete sentence')),
                    ]))),
        FilledButton(
            onPressed: busy ? null : _completePracticeStep,
            child: Text(a.answers.length + 1 == lesson.questions.length
                ? 'Finish learning'
                : verb
                    ? 'Next form'
                    : 'Next practice step')),
      ],
      if (verb)
        ExpansionTile(
            title: const Text('Compare all forms'), children: [_conjugation()]),
      ExpansionTile(title: const Text('Review the rule'), children: [_rule()]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.storage.current)
      return Scaffold(
          appBar: AppBar(title: const Text('Learning activity')),
          body: const Center(
              child: Text(
                  'Sign in to the same account to open this saved activity.')));
    return PopScope(
        canPop: !busy,
        child: Scaffold(
            backgroundColor: const Color(0xfffaf8ff),
            appBar: AppBar(
                title: Text(lesson.conjugation == null
                    ? lesson.title
                    : 'Verb practice')),
            body: SafeArea(
                child: SingleChildScrollView(
                    controller: pageScroll,
                    padding: const EdgeInsets.all(20),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                      '${lesson.level} · ${lesson.area.label}${lesson.status == 'preview' ? ' · Starter preview' : ''}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge),
                                  if (lesson.conjugation != null) ...[
                                    const SizedBox(height: 14),
                                    Text(
                                        'Verb: ${lesson.conjugation!.infinitive}',
                                        key: const Key('practice-verb'),
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color:
                                                    const Color(0xff6750a4))),
                                    Text(lesson.conjugation!.meaning,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    const SizedBox(height: 4),
                                    Text(lesson.conjugation!.label),
                                  ],
                                  if (error != null) ...[
                                    const SizedBox(height: 12),
                                    Text(error!,
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error)),
                                    TextButton(
                                        onPressed:
                                            busy ? null : () => setState(_load),
                                        child:
                                            const Text('Reopen saved activity'))
                                  ],
                                  const SizedBox(height: 14),
                                  if (attempt != null &&
                                      lesson.version < widget.lesson.version)
                                    Text(
                                        'Continuing your earlier ${lesson.questions.length}-step session. After finishing, you can start the new ${widget.lesson.questions.length}-step version.'),
                                  if (attempt == null) ...[
                                    Text(
                                        '${isTest ? 'TEST' : 'LEARN'} · ${lesson.questions.length} ${isTest ? 'questions' : lesson.conjugation != null ? 'verb forms to practise' : 'practice steps'}'),
                                    const SizedBox(height: 8),
                                    Text(lesson.objective,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall),
                                    const SizedBox(height: 12),
                                    Text(isTest
                                        ? 'Test your sentence formation. Arrange the words, check each answer, then review your score.'
                                        : lesson.conjugation != null
                                            ? 'Compare every personal form, listen, then type the forms to practise. This is guided learning without a test score.'
                                            : 'Read the rule, then complete ${lesson.questions.length} sentences by typing the missing word or phrase. Check your attempt or reveal the missing part, read the explanation, then continue. This is guided practice without a test score.'),
                                    const SizedBox(height: 8),
                                    const Text(
                                        'Finish the steps to see your summary. You can leave midway and continue from Saved sessions.'),
                                    FilledButton.icon(
                                        onPressed: busy || error != null
                                            ? null
                                            : () => _start(),
                                        icon: const Icon(
                                            Icons.play_arrow_rounded),
                                        label: Text(
                                            lesson.area == ActivityArea.grammar
                                                ? lesson.conjugation != null
                                                    ? 'Practise these forms'
                                                    : 'Start guided practice'
                                                : 'Start sentence test')),
                                    if (!isTest) _rule(),
                                    if (lesson.conjugation != null)
                                      _conjugation(),
                                  ] else if (results)
                                    ..._result()
                                  else
                                    ..._exercise(),
                                ])))))));
  }

  Future<void> _completePracticeStep() async {
    final position = attempt!.answers.length;
    await _check();
    if (mounted && feedback && attempt!.answers.length > position) _next();
  }

  List<Widget> _exercise() {
    if (!isTest) return _guidedPractice();
    final a = attempt!, q = feedback ? lastQuestion! : a.current;
    final position = feedback ? a.answers.length : a.answers.length + 1;
    final selectedResponse = feedback
        ? q.responseText(
            choice: lastAnswer!['choice'] as int?,
            order: List<int>.from(lastAnswer!['order'] as List? ?? []))
        : null;
    final correct = lastAnswer?['correct'] == true;
    return [
      Text('Task $position of ${lesson.questions.length}'),
      const SizedBox(height: 8),
      LinearProgressIndicator(
          value: a.answers.length / lesson.questions.length,
          minHeight: 8,
          semanticsLabel: 'Saved activity progress'),
      const SizedBox(height: 20),
      Text(q.prompt, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 10),
      Text(q.hint),
      const SizedBox(height: 18),
      if (feedback) ...[
        Card(
            color: correct ? const Color(0xffe3f3e9) : const Color(0xffffece6),
            elevation: 0,
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(correct ? Icons.check_circle : Icons.cancel,
                            color: correct
                                ? Colors.green.shade800
                                : Colors.red.shade800),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(
                                correct
                                    ? 'Correct!'
                                    : 'Let’s look at the target answer',
                                style: Theme.of(context).textTheme.titleMedium))
                      ]),
                      const SizedBox(height: 10),
                      Text('Your answer: $selectedResponse'),
                      if (!correct)
                        Text('Target answer: ${q.answer}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Text(q.explanation),
                      TextButton.icon(
                          onPressed: playing ? null : () => _listen(q.answer),
                          icon: const Icon(Icons.volume_up_outlined),
                          label: const Text('Hear target answer')),
                    ]))),
        FilledButton(
            onPressed: busy ? null : _next,
            child: Text(a.complete ? 'See test result' : 'Next task')),
      ] else ...[
        if (q.ordering)
          ..._wordBuilder(q)
        else
          ...List.generate(
              q.choices.length,
              (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          backgroundColor:
                              choice == i ? const Color(0xffe6dafa) : null,
                          padding: const EdgeInsets.all(16)),
                      onPressed: busy ? null : () => _draft(i, const []),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(q.choices[i]))))),
        FilledButton(
            onPressed: busy ||
                    (q.ordering
                        ? order.length != q.tokens.length
                        : choice == null)
                ? null
                : _check,
            child: const Text('Check answer')),
      ],
    ];
  }

  List<Widget> _wordBuilder(ActivityQuestion q) {
    final seed = '${attempt!.id}:${q.id}'
        .codeUnits
        .fold<int>(0, (n, c) => (n * 31 + c) & 0x7fffffff);
    final bank = List.generate(q.tokens.length, (i) => i)
      ..shuffle(Random(seed));
    return [
      Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xffd8c8ed)),
              borderRadius: BorderRadius.circular(20)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Your sentence'),
            const SizedBox(height: 8),
            if (order.isEmpty)
              const Text('Tap the words below to build your sentence.')
            else
              Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: order
                      .map((i) => InputChip(
                          label: Text(q.tokens[i]),
                          onDeleted: busy
                              ? null
                              : () => _draft(
                                  null, order.where((j) => j != i).toList())))
                      .toList()),
          ])),
      const SizedBox(height: 12),
      Wrap(
          spacing: 8,
          runSpacing: 8,
          children: bank
              .where((i) => !order.contains(i))
              .map((i) => ActionChip(
                  label: Text(q.tokens[i]),
                  onPressed: busy ? null : () => _draft(null, [...order, i])))
              .toList()),
      Wrap(children: [
        TextButton.icon(
            onPressed: busy || order.isEmpty
                ? null
                : () => _draft(null, order.take(order.length - 1).toList()),
            icon: const Icon(Icons.undo),
            label: const Text('Undo')),
        TextButton(
            onPressed:
                busy || order.isEmpty ? null : () => _draft(null, const []),
            child: const Text('Clear sentence'))
      ]),
    ];
  }

  List<Widget> _result() {
    final a = attempt!,
        score = (100 * a.correct / a.lesson.questions.length).round();
    final wrong = List.generate(a.answers.length, (i) => i)
        .where((i) => a.answers[i]['correct'] != true)
        .toList();
    return [
      Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xffeee3ff), Color(0xffffeadc)]),
              borderRadius: BorderRadius.circular(24)),
          child: Column(children: [
            Text(score >= 80 ? '🌟' : '🌱',
                style: const TextStyle(fontSize: 48)),
            Text(isTest ? 'Test complete' : 'Grammar learning complete',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text(isTest ? '$score%' : '${a.answers.length} practice steps',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xff6141a2))),
            Text(isTest
                ? '${a.correct} / ${a.lesson.questions.length} first answers correct'
                : 'Reviewed at your own pace · No test score'),
            const SizedBox(height: 10),
            Text('${isTest ? 'Tested' : 'Learned'}: ${a.lesson.objective}')
          ])),
      const SizedBox(height: 12),
      FilledButton(
          onPressed:
              busy ? null : () => LearningSessionNavigation.finish(context),
          child: const Text('Done for today')),
      const Text('This activity is finished. Further practice is optional.'),
      const SizedBox(height: 16),
      Text('What to review next',
          style: Theme.of(context).textTheme.titleLarge),
      if (!isTest)
        const Text(
            'You can stop here. For a separate challenge, try a Sentence formation test in Learn.'),
      if (isTest && wrong.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
                'You matched every target answer. Try another pattern, or practise again later.')),
      ...(isTest ? wrong : <int>[])
          .map((i) => _answerReview(a.lesson.questions[i], a.answers[i])),
      ExpansionTile(
          title: Text(isTest
              ? 'Review every answer'
              : 'Review patterns and explanations'),
          children: [
            for (var i = 0; i < a.answers.length; i++)
              _answerReview(a.lesson.questions[i], a.answers[i])
          ]),
      const SizedBox(height: 16),
      TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Explore more learning (optional)')),
      OutlinedButton(
          onPressed: busy ? null : () => _start(repeat: true),
          child: Text(
              isTest ? 'Take this test again' : 'Learn this pattern again')),
      const Text(
          'Completing the same lesson again today does not add another daily-goal credit.'),
    ];
  }

  Widget _answerReview(ActivityQuestion q, Map<String, dynamic> answer) => Card(
      elevation: 0,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(
                  !isTest
                      ? Icons.menu_book_outlined
                      : answer['correct'] == true
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                  color: answer['correct'] == true
                      ? Colors.green.shade800
                      : Colors.red.shade800),
              const SizedBox(width: 8),
              Expanded(child: Text(isTest ? q.prompt : q.workedExample))
            ]),
            const SizedBox(height: 8),
            if (isTest)
              Text(
                  'Your answer: ${q.responseText(choice: answer['choice'] as int?, order: List<int>.from(answer['order'] as List? ?? []))}'),
            if (isTest)
              Text('Target: ${q.answer}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(q.explanation),
          ])));
}
