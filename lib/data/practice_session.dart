enum PracticeMode { recognition, recall, listening }

class PracticeCard {
  final String id, prompt, answer, explanation;
  final String level;
  final PracticeMode mode;
  final List<String> options;
  final int correctOption;
  const PracticeCard(
      {required this.id,
      required this.prompt,
      required this.answer,
      required this.explanation,
      this.level = '',
      this.mode = PracticeMode.recognition,
      this.options = const [],
      this.correctOption = 0});
}

/// Only submitted choices count. Self-rated recall is reported separately.
class PracticeSession {
  final List<PracticeCard> cards;
  final Duration? limit;
  final Stopwatch clock;
  Duration _elapsedBefore = Duration.zero;
  Duration get elapsed => _elapsedBefore + clock.elapsed;
  int index = 0, correct = 0, wrong = 0, remembered = 0, again = 0;
  int? selection;
  final List<Map<String, dynamic>> outcomes = [];
  bool started = false, feedback = false, complete = false, timedOut = false;
  PracticeSession(List<PracticeCard> cards, {this.limit, Stopwatch? clock})
      : cards = List.unmodifiable(cards),
        clock = clock ?? Stopwatch();
  PracticeCard get card => cards[index];
  int get scoredTotal =>
      cards.where((c) => c.mode != PracticeMode.recall).length;
  int get recallTotal => cards.length - scoredTotal;
  int get unanswered => scoredTotal - correct - wrong;
  int get unrated => recallTotal - remembered - again;
  Duration? get remaining => limit == null
      ? null
      : (limit! - elapsed).isNegative
          ? Duration.zero
          : limit! - elapsed;
  void start() {
    if (started || cards.isEmpty) return;
    started = true;
    clock.start();
  }

  void checkTime() {
    if (started &&
        !complete &&
        !feedback &&
        limit != null &&
        elapsed >= limit!) {
      timedOut = complete = true;
      clock.stop();
    }
  }

  void select(int value) {
    checkTime();
    if (!started ||
        complete ||
        feedback ||
        value < 0 ||
        value >= card.options.length) return;
    selection = value;
  }

  void submit() {
    checkTime();
    if (!started ||
        complete ||
        feedback ||
        selection == null ||
        card.mode == PracticeMode.recall) return;
    if (selection == card.correctOption) {
      correct++;
    } else {
      wrong++;
    }
    outcomes.add({
      'id': card.id,
      'mode': card.mode.name,
      'selection': selection,
      'correct': selection == card.correctOption
    });
    feedback = true;
    clock.stop();
  }

  void reveal() {
    checkTime();
    if (!started || complete || feedback || card.mode != PracticeMode.recall)
      return;
    feedback = true;
    clock.stop();
  }

  void rate(bool recalled) {
    if (!feedback || complete || card.mode != PracticeMode.recall) return;
    if (recalled) {
      remembered++;
    } else {
      again++;
    }
    outcomes.add({
      'id': card.id,
      'mode': card.mode.name,
      'rating': recalled ? 'remembered' : 'again'
    });
    _advance();
  }

  void next() {
    if (!feedback || complete || card.mode == PracticeMode.recall) return;
    _advance();
  }

  void _advance() {
    if (index == cards.length - 1) {
      complete = true;
      clock.stop();
      return;
    }
    index++;
    selection = null;
    feedback = false;
    clock.start();
  }

  void dispose() => clock.stop();

  Map<String, dynamic> toMap() => {
        'schemaVersion': 1,
        'cards': [
          for (final c in cards)
            {
              'id': c.id,
              'prompt': c.prompt,
              'answer': c.answer,
              'explanation': c.explanation,
              'level': c.level,
              'mode': c.mode.name,
              'options': c.options,
              'correctOption': c.correctOption
            }
        ],
        'limitMilliseconds': limit?.inMilliseconds,
        'elapsedMilliseconds': elapsed.inMilliseconds,
        'index': index,
        'selection': selection,
        'started': started,
        'feedback': feedback,
        'complete': complete,
        'timedOut': timedOut,
        'outcomes':
            outcomes.map((row) => Map<String, dynamic>.from(row)).toList(),
      };
  factory PracticeSession.fromMap(Map raw) {
    if (raw['schemaVersion'] != 1 ||
        raw['cards'] is! List ||
        (raw['cards'] as List).isEmpty ||
        (raw['cards'] as List).length > 50 ||
        raw['outcomes'] is! List ||
        raw['index'] is! int ||
        raw['elapsedMilliseconds'] is! int ||
        raw['elapsedMilliseconds'] < 0) {
      throw const FormatException('Invalid test checkpoint');
    }
    final cards = (raw['cards'] as List).map((c) {
      for (final key in [
        'id',
        'prompt',
        'answer',
        'explanation',
        'level',
        'mode'
      ]) {
        if (c[key] is! String || (c[key] as String).length > 10000)
          throw const FormatException('Invalid saved question');
      }
      final mode = PracticeMode.values.byName(c['mode']);
      final options = List<String>.from(c['options']);
      if (c['id'].isEmpty ||
          options.length > 4 ||
          (mode != PracticeMode.recall &&
              (options.length < 2 ||
                  c['correctOption'] is! int ||
                  c['correctOption'] < 0 ||
                  c['correctOption'] >= options.length)))
        throw const FormatException('Invalid saved choices');
      return PracticeCard(
          id: c['id'],
          prompt: c['prompt'],
          answer: c['answer'],
          explanation: c['explanation'],
          level: c['level'],
          mode: mode,
          options: options,
          correctOption: c['correctOption']);
    }).toList();
    final limit = raw['limitMilliseconds'];
    if (limit != null && (limit is! int || limit <= 0 || limit > 86400000))
      throw const FormatException('Invalid test duration');
    final session = PracticeSession(cards,
        limit: limit == null ? null : Duration(milliseconds: limit));
    if (raw['index'] < 0 || raw['index'] >= cards.length)
      throw const FormatException('Invalid test cursor');
    session.index = raw['index'];
    for (final key in ['started', 'feedback', 'complete', 'timedOut']) {
      if (raw[key] is! bool) throw const FormatException('Invalid test state');
    }
    session.started = raw['started'];
    session.feedback = raw['feedback'];
    session.complete = raw['complete'];
    session.timedOut = raw['timedOut'];
    session.selection = raw['selection'] as int?;
    session._elapsedBefore = Duration(milliseconds: raw['elapsedMilliseconds']);
    final outcomes = List<Map<String, dynamic>>.from(
        (raw['outcomes'] as List).map((r) => Map<String, dynamic>.from(r)));
    if (outcomes.length > cards.length)
      throw const FormatException('Invalid answer count');
    for (var i = 0; i < outcomes.length; i++) {
      final row = outcomes[i], card = cards[i];
      if (row['id'] != card.id || row['mode'] != card.mode.name)
        throw const FormatException('Saved answer order changed');
      if (card.mode == PracticeMode.recall) {
        if (!['remembered', 'again'].contains(row['rating']))
          throw const FormatException('Invalid rating');
        row['rating'] == 'remembered' ? session.remembered++ : session.again++;
      } else {
        final choice = row['selection'];
        if (choice is! int ||
            choice < 0 ||
            choice >= card.options.length ||
            row['correct'] != (choice == card.correctOption))
          throw const FormatException('Invalid saved answer');
        row['correct'] == true ? session.correct++ : session.wrong++;
      }
    }
    final expected = session.complete && !session.timedOut
        ? cards.length
        : session.index +
            (session.feedback && session.card.mode != PracticeMode.recall
                ? 1
                : 0);
    if (outcomes.length != expected ||
        (session.timedOut && !session.complete) ||
        (!session.started && outcomes.isNotEmpty) ||
        (session.selection != null &&
            (session.selection! < 0 ||
                session.selection! >= session.card.options.length))) {
      throw const FormatException('Inconsistent test checkpoint');
    }
    session.outcomes.addAll(outcomes);
    if (session.started && !session.complete && !session.feedback)
      session.clock.start();
    return session;
  }
}
