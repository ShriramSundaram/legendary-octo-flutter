import 'dart:convert';
import 'dart:math';
import 'account_store.dart';
import 'learning_progress.dart';
import 'review_store.dart';

enum ActivityArea {
  grammar('Grammar'),
  sentences('Sentence formation');

  const ActivityArea(this.label);
  final String label;
}

ActivityArea activityArea(String name) =>
    ActivityArea.values.firstWhere((a) => a.name == name,
        orElse: () => throw const FormatException('Unknown learning area'));
void _require(bool valid) {
  if (!valid) throw const FormatException('Invalid learning activity');
}

bool _text(dynamic v, [int max = 2000]) =>
    v is String && v.trim().isNotEmpty && v.length <= max;
String _sentence(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');
String _bag(Iterable<String> values) =>
    (values.toList()..sort()).join('\u0000');

class ActivityQuestion {
  ActivityQuestion.fromMap(Map value)
      : id = value['id'] as String,
        prompt = value['prompt'] as String,
        hint = value['hint'] as String,
        explanation = value['explanation'] as String,
        choices = List<String>.unmodifiable(value['choices'] as List? ?? []),
        correctOption = value['correctOption'] as int?,
        tokens = List<String>.unmodifiable(value['tokens'] as List? ?? []),
        solutions =
            List<String>.unmodifiable(value['solutions'] as List? ?? []) {
    _require(
        _text(id, 100) && _text(prompt) && _text(hint) && _text(explanation));
    if (choices.isNotEmpty) {
      _require([1, 3].contains(choices.length) &&
          choices.toSet().length == choices.length &&
          choices.every((c) => _text(c)) &&
          correctOption != null &&
          correctOption! >= 0 &&
          correctOption! < choices.length &&
          tokens.isEmpty &&
          solutions.isEmpty);
    } else {
      _require(correctOption == null &&
          tokens.length >= 3 &&
          tokens.length <= 28 &&
          tokens.every((t) => _text(t, 100)) &&
          solutions.isNotEmpty &&
          solutions.length <= 8);
      for (final solution in solutions) {
        _require(_text(solution) &&
            _bag(_sentence(solution).split(' ')) == _bag(tokens));
      }
    }
  }
  final String id, prompt, hint, explanation;
  final List<String> choices, tokens, solutions;
  final int? correctOption;
  bool get ordering => tokens.isNotEmpty;
  String get answer => ordering ? solutions.first : choices[correctOption!];
  String get workedExample => prompt.contains('___')
      ? prompt.replaceFirst(RegExp(r'^.*?:\s*'), '').replaceAll('___', answer)
      : answer;
  String responseText({int? choice, List<int> order = const []}) {
    if (!ordering) {
      _require(choice != null &&
          choice >= 0 &&
          choice < choices.length &&
          order.isEmpty);
      return choices[choice!];
    }
    _require(choice == null &&
        order.length == tokens.length &&
        order.toSet().length == tokens.length &&
        order.every((i) => i >= 0 && i < tokens.length));
    return order.map((i) => tokens[i]).join(' ');
  }

  bool accepts({int? choice, List<int> order = const []}) {
    final response = responseText(choice: choice, order: order);
    return ordering
        ? solutions.map(_sentence).contains(_sentence(response))
        : choice == correctOption;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'prompt': prompt,
        'hint': hint,
        'explanation': explanation,
        if (ordering) ...{
          'tokens': tokens,
          'solutions': solutions
        } else ...{
          'choices': choices,
          'correctOption': correctOption
        }
      };
}

class ActivityLesson {
  ActivityLesson.fromMap(Map value)
      : id = value['id'] as String,
        version = value['version'] as int,
        area = activityArea(value['area'] as String),
        level = value['level'] as String,
        title = value['title'] as String,
        objective = value['objective'] as String,
        rule = value['rule'] as String,
        status = value['status'] as String,
        conjugation = value['conjugation'] == null
            ? null
            : VerbConjugation.fromMap(value['conjugation']),
        examples = List<Map<String, String>>.unmodifiable(
            (value['examples'] as List).map((v) =>
                Map<String, String>.unmodifiable(Map<String, String>.from(v)))),
        questions = List<ActivityQuestion>.unmodifiable(
            (value['questions'] as List)
                .map((q) => ActivityQuestion.fromMap(q))) {
    _require(_text(id, 100) &&
        version >= 1 &&
        version <= 10000 &&
        ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].contains(level) &&
        _text(title, 150) &&
        _text(objective) &&
        _text(rule, 4000) &&
        ['preview', 'published'].contains(status) &&
        examples.isNotEmpty &&
        examples.length <= 4 &&
        examples.every((e) => _text(e['de']) && _text(e['en'])) &&
        questions.isNotEmpty &&
        questions.length <= 30 &&
        questions.map((q) => q.id).toSet().length == questions.length &&
        questions.every((q) => q.ordering == (area == ActivityArea.sentences)));
    if (conjugation != null) {
      _require(area == ActivityArea.grammar && questions.length == 7);
      for (var i = 0; i < 7; i++) {
        _require(questions[i].answer == conjugation!.forms[i]['form']);
      }
    }
  }
  final String id, level, title, objective, rule, status;
  final VerbConjugation? conjugation;
  final int version;
  final ActivityArea area;
  final List<Map<String, String>> examples;
  final List<ActivityQuestion> questions;
  Map<String, dynamic> toMap() => {
        'id': id,
        'version': version,
        'area': area.name,
        'level': level,
        'title': title,
        'objective': objective,
        'rule': rule,
        'status': status,
        if (conjugation != null) 'conjugation': conjugation!.toMap(),
        'examples': examples,
        'questions': questions.map((q) => q.toMap()).toList()
      };
  ActivityLesson forAttempt(Random random) {
    final data = toMap();
    data['questions'] = questions.map((q) {
      final row = q.toMap();
      if (!q.ordering) {
        final indices = List.generate(q.choices.length, (i) => i)
          ..shuffle(random);
        row['choices'] = indices.map((i) => q.choices[i]).toList();
        row['correctOption'] = indices.indexOf(q.correctOption!);
      }
      return row;
    }).toList();
    return ActivityLesson.fromMap(data);
  }
}

class VerbConjugation {
  VerbConjugation.fromMap(Map value)
      : infinitive = value['infinitive'] as String,
        meaning = value['meaning'] as String,
        tense = value['tense'] as String,
        label = value['label'] as String,
        extension = value['extension'] as bool,
        forms = List<Map<String, String>>.unmodifiable((value['forms'] as List)
            .map((v) => Map<String, String>.unmodifiable(
                Map<String, String>.from(v)))) {
    _require(_text(infinitive, 100) &&
        _text(meaning, 150) &&
        _text(label, 100) &&
        [
          'present',
          'perfect',
          'future',
          'preterite',
          'pluperfect',
          'conditional',
          'reported',
          'futurePerfect'
        ].contains(tense) &&
        forms.length == 7);
    const people = ['ich', 'du', 'er / sie / es', 'wir', 'ihr', 'sie', 'Sie'];
    for (var i = 0; i < 7; i++) {
      _require(forms[i]['person'] == people[i] && _text(forms[i]['form'], 200));
    }
  }
  final String infinitive, meaning, tense, label;
  final bool extension;
  final List<Map<String, String>> forms;
  Map<String, dynamic> toMap() => {
        'infinitive': infinitive,
        'meaning': meaning,
        'tense': tense,
        'label': label,
        'extension': extension,
        'forms': forms
      };
}

List<ActivityLesson> decodeActivities(String source) {
  final data = jsonDecode(source) as Map;
  _require(data['schemaVersion'] == 1 && data['lessons'] is List);
  final lessons =
      (data['lessons'] as List).map((m) => ActivityLesson.fromMap(m)).toList();
  _require(lessons.length <= 1000 &&
      lessons.map((l) => l.id).toSet().length == lessons.length);
  return lessons;
}

class ActivityAttempt {
  ActivityAttempt.fromMap(Map value)
      : id = value['id'] as String,
        lesson = ActivityLesson.fromMap(value['lesson'] as Map),
        startedAt = DateTime.parse(value['startedAt']),
        updatedAt = DateTime.parse(value['updatedAt']),
        completedAt = value['completedAt'] == null
            ? null
            : DateTime.parse(value['completedAt']),
        completedDay = value['completedDay'] as String?,
        answers = List<Map<String, dynamic>>.unmodifiable(
            (value['answers'] as List)
                .map((a) => Map<String, dynamic>.unmodifiable({
                      ...Map<String, dynamic>.from(a),
                      if (a['order'] is List)
                        'order': List<int>.unmodifiable(a['order'])
                    }))) {
    _require(value['schemaVersion'] == 1 &&
        RegExp(r'^[a-f0-9]{32}$').hasMatch(id) &&
        answers.length <= lesson.questions.length);
    for (var i = 0; i < answers.length; i++) {
      final a = answers[i], q = lesson.questions[i];
      _require(a['questionId'] == q.id && a['correct'] is bool);
      _require(q.accepts(
              choice: a['choice'] as int?,
              order: List<int>.from(a['order'] as List? ?? [])) ==
          a['correct']);
    }
    _require(complete == (completedAt != null) &&
        complete == (completedDay != null));
    if (completedDay != null)
      _require(RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(completedDay!) &&
          DateTime.tryParse(completedDay!) != null);
  }
  factory ActivityAttempt.start(ActivityLesson lesson, DateTime now,
          {Random? random}) =>
      ActivityAttempt.fromMap({
        'schemaVersion': 1,
        'id': newReviewSessionId(),
        'lesson': lesson.forAttempt(random ?? Random.secure()).toMap(),
        'startedAt': now.toUtc().toIso8601String(),
        'updatedAt': now.toUtc().toIso8601String(),
        'completedAt': null,
        'completedDay': null,
        'answers': <Map<String, dynamic>>[]
      });
  final String id;
  final ActivityLesson lesson;
  final DateTime startedAt, updatedAt;
  final DateTime? completedAt;
  final String? completedDay;
  final List<Map<String, dynamic>> answers;
  bool get complete => answers.length == lesson.questions.length;
  int get correct => answers.where((a) => a['correct'] == true).length;
  ActivityQuestion get current => lesson.questions[answers.length];
  ActivityAttempt answer(DateTime now,
      {int? choice, List<int> order = const []}) {
    if (complete) throw StateError('Activity already complete');
    final q = current, done = answers.length + 1 == lesson.questions.length;
    return ActivityAttempt.fromMap({
      ...toMap(),
      'updatedAt': now.toUtc().toIso8601String(),
      'answers': [
        ...answers,
        {
          'questionId': q.id,
          if (q.ordering) 'order': order else 'choice': choice,
          'correct': q.accepts(choice: choice, order: order)
        }
      ],
      'completedAt': done ? now.toUtc().toIso8601String() : null,
      'completedDay': done ? learningDay(now.toLocal()) : null
    });
  }

  Map<String, dynamic> toMap() => {
        'schemaVersion': 1,
        'id': id,
        'lesson': lesson.toMap(),
        'startedAt': startedAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'completedDay': completedDay,
        'answers': jsonDecode(jsonEncode(answers))
      };
}

Map<String, dynamic> emptyActivityLedger() => {
      'schemaVersion': 1,
      'attempts': <String, dynamic>{},
      'goals': {'grammar': 1, 'sentences': 1}
    };
Map<String, dynamic> validateActivityLedger(dynamic raw) {
  if (raw == null) return emptyActivityLedger();
  final value = Map<String, dynamic>.from(raw as Map);
  _require(value['schemaVersion'] == 1 &&
      value['attempts'] is Map &&
      (value['attempts'] as Map).length <= 2000 &&
      value['goals'] is Map);
  for (final entry in (value['attempts'] as Map).entries) {
    final attempt = ActivityAttempt.fromMap(entry.value);
    _require(attempt.id == entry.key);
  }
  for (final area in ActivityArea.values) {
    final g = value['goals'][area.name];
    _require(g is int && g >= 1 && g <= 5);
  }
  return value;
}

abstract class ActivityStorage {
  bool get current;
  Map<String, dynamic> read();
  Map<String, dynamic>? readDraft(String id);
  Future<void> start(ActivityAttempt attempt);
  Future<ActivityAttempt> submit(String id, int expectedPosition, DateTime now,
      {int? choice, List<int> order = const []});
  Future<void> saveDraft(String id, Map<String, dynamic>? draft);
  Future<void> setGoal(ActivityArea area, int goal);
}

class AccountActivityStorage implements ActivityStorage {
  AccountActivityStorage(this.account);
  final AccountStore account;
  static const key = 'learningActivitiesV1',
      draftKey = 'learningActivityDraftsV1';
  @override
  bool get current => AccountStore.activeUid == account.uid;
  @override
  Map<String, dynamic> read() => validateActivityLedger(account.get(key));
  @override
  Map<String, dynamic>? readDraft(String id) {
    final row = (account.get(draftKey) as Map?)?[id];
    return row is Map ? Map<String, dynamic>.from(row) : null;
  }

  Future<T> _update<T>(Future<T> Function() action) =>
      serializedReviewUpdate(AccountReviewStorage(account), action);
  @override
  Future<void> start(ActivityAttempt attempt) => _update(() async {
        final ledger = read(),
            attempts = Map<String, dynamic>.from(ledger['attempts']);
        if (attempts.containsKey(attempt.id) || attempts.length >= 2000)
          throw StateError('Activity history capacity reached');
        attempts[attempt.id] = attempt.toMap();
        await account.put(key, {...ledger, 'attempts': attempts});
        account.containsKey(key);
      });
  @override
  Future<ActivityAttempt> submit(String id, int expectedPosition, DateTime now,
          {int? choice, List<int> order = const []}) =>
      _update(() async {
        final ledger = read(),
            attempts = Map<String, dynamic>.from(ledger['attempts']);
        final previous = ActivityAttempt.fromMap(attempts[id]);
        if (previous.complete || previous.answers.length != expectedPosition)
          throw StateError('Saved activity changed; reopen it');
        attempts[id] =
            previous.answer(now, choice: choice, order: order).toMap();
        await account.put(key, {...ledger, 'attempts': attempts});
        return ActivityAttempt.fromMap(read()['attempts'][id]);
      });
  @override
  Future<void> saveDraft(String id, Map<String, dynamic>? draft) =>
      _update(() async {
        final rows = Map<String, dynamic>.from(account
            .get(draftKey, defaultValue: const <String, dynamic>{}) as Map);
        if (draft == null)
          rows.remove(id);
        else
          rows[id] = jsonDecode(jsonEncode(draft));
        if (rows.length > 2000) throw StateError('Draft capacity reached');
        await account.put(draftKey, rows);
        account.containsKey(draftKey);
      });
  @override
  Future<void> setGoal(ActivityArea area, int goal) => _update(() async {
        if (goal < 1 || goal > 5) throw ArgumentError('Invalid activity goal');
        final ledger = read();
        await account.put(key, {
          ...ledger,
          'goals': {...ledger['goals'] as Map, area.name: goal}
        });
        account.containsKey(key);
      });
}

List<ActivityAttempt> activityAttempts(ActivityStorage storage) =>
    (storage.read()['attempts'] as Map)
        .values
        .map((a) => ActivityAttempt.fromMap(a))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

class ActivityProgress {
  ActivityProgress(
      Iterable<ActivityAttempt> attempts, ActivityArea area, DateTime now) {
    final local = now.toLocal();
    final today = learningDay(local),
        start = learningDay(DateTime(local.year, local.month, local.day - 6));
    final days = <String>{}, todayIds = <String>{}, seen = <String>{};
    for (final a in attempts) {
      if (a.lesson.area != area || !seen.add(a.id)) continue;
      if (a.complete) {
        if (a.completedDay == today) todayIds.add(a.lesson.id);
        if (a.completedDay!.compareTo(start) >= 0 &&
            a.completedDay!.compareTo(today) <= 0)
          days.add('${a.completedDay}:${a.lesson.id}');
      }
      final day = learningDay(a.updatedAt.toLocal());
      if (day.compareTo(start) >= 0 && day.compareTo(today) <= 0) {
        answered += a.answers.length;
        correct += a.correct;
      }
    }
    completedToday = todayIds.length;
    completedWeek = days.length;
  }
  int completedToday = 0, completedWeek = 0, correct = 0, answered = 0;
}
