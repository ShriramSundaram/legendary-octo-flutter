import 'package:flutter/material.dart';

class LearningHomeAction {
  const LearningHomeAction(
      {required this.id,
      required this.title,
      required this.instruction,
      required this.button,
      required this.icon,
      required this.color,
      required this.onPressed,
      this.status,
      this.secondaryLabel,
      this.onSecondaryPressed,
      this.progress});
  final String id, title, instruction, button;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final String? status;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final double? progress;
}

/// Four visible actions, each leading to its own kind of practice.
class LearningHomeActions extends StatelessWidget {
  const LearningHomeActions(
      {super.key, required this.actions, this.completedToday = false});
  final List<LearningHomeAction> actions;
  final bool completedToday;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Choose your practice',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        if (completedToday)
          const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                  '✓ Activity completed today · More practice is optional')),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, constraints) {
          final twoColumns = constraints.maxWidth >= 360 &&
              MediaQuery.textScalerOf(context).scale(14) <= 19;
          if (!twoColumns)
            return Column(children: [
              for (final action in actions)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _card(context, action)),
            ]);
          return Column(children: [
            for (var i = 0; i < actions.length; i += 2)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IntrinsicHeight(
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        Expanded(child: _card(context, actions[i])),
                        const SizedBox(width: 12),
                        if (i + 1 < actions.length)
                          Expanded(child: _card(context, actions[i + 1]))
                        else
                          const Expanded(child: SizedBox()),
                      ]))),
          ]);
        }),
      ]);

  Widget _card(BuildContext context, LearningHomeAction action) => Container(
      key: ValueKey('home-action-${action.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Color.alphaBlend(action.color.withAlpha(18), Colors.white),
          border: Border.all(color: action.color.withAlpha(50)),
          borderRadius: BorderRadius.circular(22)),
      child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(action.icon, color: action.color, size: 28),
              const SizedBox(height: 8),
              Text(action.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(action.instruction,
                  style: Theme.of(context).textTheme.bodyMedium),
              if (action.status != null) ...[
                const SizedBox(height: 10),
                Text(action.status!,
                    style: Theme.of(context).textTheme.labelMedium),
              ],
              if (action.progress != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(
                    value: action.progress!.clamp(0.0, 1.0),
                    color: action.color,
                    backgroundColor: action.color.withAlpha(24),
                    semanticsLabel: '${action.title} saved progress'),
              ],
            ]),
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                          key: ValueKey('home-open-${action.id}'),
                          style: FilledButton.styleFrom(
                              backgroundColor: action.color,
                              foregroundColor: Colors.white),
                          onPressed: action.onPressed,
                          child: Text(action.button)),
                      if (action.secondaryLabel != null)
                        TextButton.icon(
                            onPressed: action.onSecondaryPressed,
                            icon: const Icon(Icons.add_alarm, size: 18),
                            label: Text(action.secondaryLabel!)),
                    ])),
          ]));
}
