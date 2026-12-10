import 'learning_activities.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'review_scheduler.dart';
import 'practice_session.dart';

const syncKinds = {
  'learningAttempt',
  'learningGoal',
  'reviewState',
  'reviewSession',
  'reviewEvent',
  'legacyDay',
  'legacyCredit',
  'wordGoal',
  'missionGoal',
  'missionAttempt',
  'testAttempt',
  'testResult',
  'preference',
  'reviewPointer',
  'missionPointer'
};
String canonicalJson(dynamic value) {
  dynamic sort(dynamic v) {
    if (v is Map) {
      final keys = v.keys.map((k) => k.toString()).toList()..sort();
      return {for (final k in keys) k: sort(v[k])};
    }
    if (v is List) return v.map(sort).toList();
    return v;
  }

  return jsonEncode(sort(value));
}

String syncHash(String value) => sha256.convert(utf8.encode(value)).toString();

class CloudRecord {
  CloudRecord(
      {required this.kind,
      required this.key,
      required this.writer,
      required this.revision,
      this.serverAt,
      required Map<String, dynamic> data,
      required this.at})
      : data = Map<String, dynamic>.unmodifiable(
            jsonDecode(canonicalJson(data)) as Map) {
    if (!syncKinds.contains(kind) ||
        key.isEmpty ||
        key.length > 160 ||
        !RegExp(r'^[a-f0-9]{32}$').hasMatch(writer) ||
        revision < 1 ||
        revision > 1000000000 ||
        utf8.encode(canonicalJson(data)).length > 200000 ||
        DateTime.tryParse(at) == null) {
      throw const FormatException('Invalid cloud checkpoint');
    }
    void require(bool value) {
      if (!value) throw const FormatException('Invalid checkpoint payload');
    }

    bool count(dynamic n, int max) => n is int && n >= 0 && n <= max;
    if (kind == 'reviewState') {
      require(decodeReviewState(data).itemId == key);
    } else if (kind == 'reviewSession') {
      require(data['id'] == key &&
          data['ids'] is List &&
          (data['ids'] as List).length <= 10 &&
          count(data['position'], 10) &&
          count(data['again'], 10) &&
          count(data['remembered'], 10));
      require(data['position'] <= (data['ids'] as List).length &&
          data['again'] + data['remembered'] == data['position']);
    } else if (kind == 'reviewPointer' || kind == 'missionPointer') {
      require(data['id'] is String &&
          (data['id'] as String).isNotEmpty &&
          (data['id'] as String).length <= 160);
    } else if (kind == 'reviewEvent') {
      require(data['day'] is String &&
          RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(data['day']) &&
          DateTime.tryParse(data['day']) != null &&
          data['remembered'] is bool &&
          data['sessionComplete'] is bool);
    } else if (kind == 'legacyDay') {
      require(['again', 'remembered', 'sessions']
          .every((k) => count(data[k], 1000000000)));
    } else if (kind == 'legacyCredit') {
      require(data['id'] == key);
    } else if (kind == 'wordGoal' || kind == 'missionGoal') {
      require(data['goal'] is int &&
          data['goal'] >= 1 &&
          data['goal'] <= (kind == 'missionGoal' ? 5 : 100));
    } else if (kind == 'learningAttempt') {
      require(ActivityAttempt.fromMap(data).id == key);
    } else if (kind == 'learningGoal') {
      require(['grammar', 'sentences'].contains(key) &&
          data['goal'] is int &&
          data['goal'] >= 1 &&
          data['goal'] <= 5);
    } else if (kind == 'testAttempt') {
      require(data['id'] == key);
      final parsed = PracticeSession.fromMap(data);
      parsed.dispose();
    } else if (kind == 'testResult') {
      require(data['id'] == key &&
          count(data['correct'], 50) &&
          count(data['wrong'], 50) &&
          DateTime.tryParse('${data['completedAt']}') != null);
    } else if (kind == 'missionAttempt') {
      require(data['id'] == key &&
          data['missionId'] is String &&
          data['contentVersion'] is int &&
          count(data['position'], 10) &&
          data['feedback'] is bool &&
          data['answers'] is Map &&
          (data['answers'] as Map).length <= 10 &&
          data['revision'] is int);
    } else if (kind == 'preference') {
      require((key == 'CurrentLevel' &&
              ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].contains(data['value'])) ||
          (key == 'UserName' &&
              data['value'] is String &&
              (data['value'] as String).length <= 100));
    }
  }
  final String kind, key, writer, at;
  final int revision;
  final int? serverAt;
  final Map<String, dynamic> data;
  String get logicalId => '$kind|$key';
  String get id => syncHash('$logicalId|$writer');
  Map<String, dynamic> toMap({bool local = false}) => {
        if (local && serverAt != null) 'serverAt': serverAt,
        'schemaVersion': 1,
        'kind': kind,
        'key': key,
        'writer': writer,
        'revision': revision,
        'payload': canonicalJson(data),
        'at': at
      };
  factory CloudRecord.fromMap(Map value) {
    if (value['schemaVersion'] != 1)
      throw const FormatException('Cloud schema mismatch');
    return CloudRecord(
        kind: value['kind'] as String,
        key: value['key'] as String,
        writer: value['writer'] as String,
        revision: value['revision'] as int,
        at: value['at'] as String,
        serverAt: value['serverAt'] as int?,
        data: Map<String, dynamic>.from(
            jsonDecode(value['payload'] as String) as Map));
  }
}

/// Keep the furthest checkpoint for an attempt. Ties use a Lamport revision and
/// writer ID, never summed summary counters. Each writer's branch stays in cloud.
CloudRecord mergeCloudRecord(CloudRecord a, CloudRecord b) {
  if (a.logicalId != b.logicalId) throw ArgumentError('Different records');
  if (a.kind == 'legacyDay') {
    final first = (a.data['again'] as int) + (a.data['remembered'] as int);
    final second = (b.data['again'] as int) + (b.data['remembered'] as int);
    if (first != second) return first > second ? a : b;
    final order = canonicalJson(a.data).compareTo(canonicalJson(b.data));
    if (order != 0) return order > 0 ? a : b;
  }
  int compare;
  if (a.kind == 'learningAttempt') {
    compare = (a.data['answers'] as List)
        .length
        .compareTo((b.data['answers'] as List).length);
  } else if (a.kind == 'reviewSession') {
    compare = (a.data['position'] as int).compareTo(b.data['position'] as int);
  } else if (a.kind == 'missionAttempt') {
    compare =
        ((a.data['position'] as int) * 2 + (a.data['feedback'] == true ? 1 : 0))
            .compareTo((b.data['position'] as int) * 2 +
                (b.data['feedback'] == true ? 1 : 0));
    if (compare == 0)
      compare = ((a.data['revision'] as int?) ?? 0)
          .compareTo((b.data['revision'] as int?) ?? 0);
  } else if (a.kind == 'testAttempt') {
    compare = (a.data['outcomes'] as List)
        .length
        .compareTo((b.data['outcomes'] as List).length);
    if (compare == 0)
      compare = (a.data['complete'] == true ? 1 : 0)
          .compareTo(b.data['complete'] == true ? 1 : 0);
    if (compare == 0)
      compare = (a.data['index'] as int).compareTo(b.data['index'] as int);
  } else {
    compare = 0;
  }
  if (compare == 0) compare = a.revision.compareTo(b.revision);
  if (compare == 0) compare = a.writer.compareTo(b.writer);
  if (compare == 0)
    compare = canonicalJson(a.data).compareTo(canonicalJson(b.data));
  return compare >= 0 ? a : b;
}

Map<String, Map<String, dynamic>> extractCloudData(String name, dynamic value) {
  final result = <String, Map<String, dynamic>>{};
  void add(String kind, String key, Map data) => result['$kind|$key'] = {
        ...Map<String, dynamic>.from(data),
        if (kind == 'missionAttempt' && data['revision'] == null) 'revision': 1
      };
  if (name == 'learningActivitiesV1') {
    final ledger = validateActivityLedger(value);
    for (final e in (ledger['attempts'] as Map).entries)
      add('learningAttempt', e.key, e.value);
    for (final e in (ledger['goals'] as Map).entries)
      add('learningGoal', e.key, {'goal': e.value});
  } else if (name == 'learningReviewV1' && value is Map) {
    for (final entry in (value['states'] as Map? ?? {}).entries)
      add('reviewState', entry.key, entry.value);
    final sessions = {...value['sessionsV1'] as Map? ?? {}};
    if (value['session'] is Map) {
      final session = Map<String, dynamic>.from(value['session']);
      session['id'] ??=
          'legacy_${syncHash(canonicalJson(session)).substring(0, 32)}';
      sessions[session['id']] = session;
      add('reviewPointer', 'current', {'id': session['id']});
    }
    for (final e in sessions.entries) add('reviewSession', e.key, e.value);
    final progress = value['progressV1'] as Map? ?? {};
    add('wordGoal', 'daily', {'goal': progress['goal'] ?? 10});
    final events = progress['events'] as Map? ?? {};
    final eventDays = <String, List<int>>{};
    for (final e in events.entries) {
      add('reviewEvent', e.key, e.value);
      final totals = eventDays.putIfAbsent(e.value['day'], () => [0, 0, 0]);
      totals[e.value['remembered'] == true ? 1 : 0]++;
      if (e.value['sessionComplete'] == true) totals[2]++;
    }
    for (final id in progress['credited'] as List? ?? []) {
      if (!events.containsKey(id)) add('legacyCredit', id, {'id': id});
    }
    for (final e in (progress['days'] as Map? ?? {}).entries) {
      final row = Map<String, dynamic>.from(e.value);
      final totals = eventDays[e.key] ?? [0, 0, 0];
      row['again'] = (row['again'] as int) - totals[0];
      row['remembered'] = (row['remembered'] as int) - totals[1];
      row['sessions'] = (row['sessions'] as int) - totals[2];
      if (row.values.any((v) => v is! int || v < 0))
        throw const FormatException('Invalid legacy totals');
      if (row.values.any((v) => v > 0)) add('legacyDay', e.key, row);
    }
  } else if (name == 'missionSessionsV1' && value is Map) {
    for (final e in (value['latest'] as Map).entries)
      add('missionPointer', e.key, {'id': e.value});
    for (final e in (value['attempts'] as Map).entries)
      add('missionAttempt', e.key, e.value);
  } else if (name.startsWith('missionLatestV1:') && value is Map) {
    add('missionAttempt', value['id'], value);
  } else if (name == 'practiceSessionsV1' && value is List) {
    for (final r in value) add('testResult', r['id'], r);
  } else if (name == 'testCheckpointsV1' && value is Map) {
    for (final e in value.entries) add('testAttempt', e.key, e.value);
  } else if (name == 'missionDailyGoalV1') {
    add('missionGoal', 'daily', {'goal': value});
  } else if (name == 'CurrentLevel' || name == 'UserName') {
    add('preference', name, {'value': value});
  }
  return result;
}

/// Project normalized records back to the existing local schemas. Cloud restore
/// uses putAll directly and never queues these restored values as new defaults.
Map<String, dynamic> projectCloudData(Iterable<CloudRecord> records) {
  final byKind = <String, List<CloudRecord>>{};
  for (final r in records) {
    byKind.putIfAbsent(r.kind, () => []).add(r);
  }
  List<CloudRecord> rows(String k) => byKind[k] ?? [];
  final result = <String, dynamic>{};
  if (rows('learningAttempt').isNotEmpty || rows('learningGoal').isNotEmpty) {
    result['learningActivitiesV1'] = {
      'schemaVersion': 1,
      'attempts': {for (final r in rows('learningAttempt')) r.key: r.data},
      'goals': {
        'grammar': 1,
        'sentences': 1,
        for (final r in rows('learningGoal')) r.key: r.data['goal']
      }
    };
    validateActivityLedger(result['learningActivitiesV1']);
  }
  final states = {for (final r in rows('reviewState')) r.key: r.data};
  int order(CloudRecord a, CloudRecord b) {
    final comparison = a.revision.compareTo(b.revision);
    return comparison == 0 ? a.writer.compareTo(b.writer) : comparison;
  }

  final sessions = rows('reviewSession')..sort(order);
  final days = <String, Map<String, dynamic>>{};
  for (final r in rows('legacyDay')) days[r.key] = Map.from(r.data);
  final credits = rows('legacyCredit').map((r) => r.key).toSet();
  final events = <String, dynamic>{};
  for (final r in rows('reviewEvent')) {
    events[r.key] = r.data;
    if (!credits.add(r.key)) continue;
    final day = r.data['day'] as String;
    final row = days.putIfAbsent(
        day, () => {'again': 0, 'remembered': 0, 'sessions': 0});
    final rating = r.data['remembered'] == true ? 'remembered' : 'again';
    row[rating] = (row[rating] as int) + 1;
    row['sessions'] =
        (row['sessions'] as int) + (r.data['sessionComplete'] == true ? 1 : 0);
  }
  Map<String, dynamic> sessionData(CloudRecord record) {
    final value = Map<String, dynamic>.from(record.data);
    final position = value['position'] as int;
    final answers = [
      for (var i = 0; i < position; i++) events['${record.key}:$i']
    ];
    // New sessions have one stable event per answer. Reconcile the displayed
    // result with merged answers when two devices answered the same position.
    // Old sessions without complete event coverage retain their legacy totals.
    if (answers.every((a) => a is Map)) {
      final remembered = answers.where((a) => a['remembered'] == true).length;
      value['remembered'] = remembered;
      value['again'] = position - remembered;
    }
    return value;
  }

  if (states.isNotEmpty ||
      sessions.isNotEmpty ||
      byKind.containsKey('wordGoal') ||
      credits.isNotEmpty) {
    final orderedDays = days.keys.toList()..sort();
    result['learningReviewV1'] = {
      'schemaVersion': 1,
      'states': states,
      'sessionsV1': {for (final r in sessions) r.key: sessionData(r)},
      'session': sessions.isEmpty
          ? null
          : sessionData(sessions.firstWhere(
              (r) => rows('reviewPointer').any((p) => p.data['id'] == r.key),
              orElse: () => sessions.last)),
      'progressV1': {
        'schemaVersion': 1,
        'goal': rows('wordGoal').isEmpty
            ? 10
            : rows('wordGoal').single.data['goal'],
        'days': {
          for (final day in orderedDays
              .skip(orderedDays.length > 400 ? orderedDays.length - 400 : 0))
            day: days[day]
        },
        'credited':
            credits.toList().reversed.take(5000).toList().reversed.toList(),
        'events': events
      }
    };
  }
  final attempts = rows('missionAttempt')..sort(order);
  if (attempts.isNotEmpty)
    result['missionSessionsV1'] = {
      'schemaVersion': 1,
      'attempts': {for (final r in attempts) r.key: r.data},
      'latest': {for (final r in attempts) r.data['missionId']: r.key}
    };
  if (attempts.isNotEmpty) {
    for (final pointer in rows('missionPointer')) {
      if (attempts.any((a) =>
          a.key == pointer.data['id'] && a.data['missionId'] == pointer.key))
        result['missionSessionsV1']['latest'][pointer.key] = pointer.data['id'];
    }
  }
  final tests = rows('testResult')
    ..sort((a, b) =>
        ('${a.data['completedAt']}').compareTo('${b.data['completedAt']}'));
  if (tests.isNotEmpty)
    result['practiceSessionsV1'] =
        tests.reversed.take(50).toList().reversed.map((r) => r.data).toList();
  if (rows('testAttempt').isNotEmpty)
    result['testCheckpointsV1'] = {
      for (final r in rows('testAttempt')) r.key: r.data
    };
  if (rows('missionGoal').isNotEmpty)
    result['missionDailyGoalV1'] = rows('missionGoal').single.data['goal'];
  for (final r in rows('preference')) result[r.key] = r.data['value'];
  return result;
}
