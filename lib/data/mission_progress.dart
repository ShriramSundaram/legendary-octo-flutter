import 'learning_progress.dart';
import 'missions.dart';

class MissionProgress {
  const MissionProgress(this.today, this.week, this.correct, this.answered);
  final int today, week, correct, answered;
  factory MissionProgress.fromHistory(List<Mission> definitions,
      Iterable<Map<String, dynamic>> history, DateTime now) {
    final local = now.toLocal();
    final today = learningDay(local);
    final start = learningDay(DateTime(local.year, local.month, local.day - 6));
    final uniqueToday = <String>{},
        uniqueWeek = <String>{},
        attempts = <String>{};
    var correct = 0, answered = 0;
    for (final record in history) {
      if (record['id'] is! String || !attempts.add(record['id'])) continue;
      final matching = definitions.where((m) =>
          m.id == record['missionId'] && m.version == record['contentVersion']);
      if (matching.isEmpty) continue;
      final mission = matching.first;
      MissionController.validateSnapshot(mission, record);
      if (record['position'] != mission.steps.length) continue;
      final completed = DateTime.tryParse('${record['completedAt']}');
      if (completed == null) continue;
      final day =
          record['completedDay'] as String? ?? learningDay(completed.toLocal());
      if (day == today) uniqueToday.add(mission.id);
      if (day.compareTo(start) >= 0 && day.compareTo(today) <= 0) {
        uniqueWeek.add('$day:${mission.id}');
        for (final step in mission.steps) {
          answered++;
          if (record['answers'][step.id]['first'] == step.correct) correct++;
        }
      }
    }
    return MissionProgress(
        uniqueToday.length, uniqueWeek.length, correct, answered);
  }
}
