import 'package:flutter/material.dart';

enum LearningArea {
  words('Words', 'Words', Icons.menu_book_outlined),
  grammar('Grammar · Learn', 'Grammar', Icons.school_outlined),
  sentences('Sentence formation · Test', 'Sentences', Icons.quiz_outlined),
  missions('Missions', 'Conversations', Icons.forum_outlined);

  const LearningArea(this.label, this.goalLabel, this.icon);
  final String label, goalLabel;
  final IconData icon;
}

class LearningAreaSelector extends StatelessWidget {
  const LearningAreaSelector(
      {super.key,
      required this.selected,
      required this.onChanged,
      this.goals = false});
  final LearningArea selected;
  final ValueChanged<LearningArea> onChanged;
  final bool goals;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final area in LearningArea.values)
          Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                  avatar: Icon(area.icon, size: 18),
                  label: Text(goals ? area.goalLabel : area.label),
                  selected: selected == area,
                  onSelected: (_) => onChanged(area)))
      ]));
}
