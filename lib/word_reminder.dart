import 'package:flutter/material.dart';
import 'data/content_catalog.dart';
import 'data/offline_vocabulary.dart';
import 'data/offline_vocabulary_loader.dart';
import 'data/reminder_controller.dart';
import 'reminder_panel.dart' show pickReminderDuration;
import 'reminder_runtime.dart';

Future<bool> showWordReminder(
  BuildContext context, {
  required String itemId,
  required String level,
  required String german,
  required String meaning,
  ReminderController? controller,
}) async {
  try {
    final captured = controller ?? await ReminderRuntime.current();
    if (!context.mounted) return false;
    final duration = await showDialog<Duration>(
        context: context,
        builder: (_) => _WordReminderDialog(
            german: german,
            meaning: meaning,
            replacing: captured.settings.hasTimer));
    if (duration == null) return false;
    await captured.startTimer(duration, level: level, itemId: itemId);
    if (context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Reminder set for $german.')));
    return true;
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Could not set the reminder. Check notification permission and try again.')));
    return false;
  }
}

class _WordReminderDialog extends StatefulWidget {
  const _WordReminderDialog(
      {required this.german, required this.meaning, required this.replacing});
  final String german, meaning;
  final bool replacing;
  @override
  State<_WordReminderDialog> createState() => _WordReminderDialogState();
}

class _WordReminderDialogState extends State<_WordReminderDialog> {
  Duration duration = const Duration(minutes: 10);
  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Remind me about this word'),
          content: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                Text(widget.german,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
                Text(widget.meaning),
                const SizedBox(height: 16),
                const Text('Remind me in'),
                Wrap(spacing: 8, children: [
                  for (final minutes in [5, 10, 30, 60])
                    ChoiceChip(
                        label: Text(minutes == 60 ? '1 hour' : '$minutes min'),
                        selected: duration == Duration(minutes: minutes),
                        onSelected: (_) => setState(
                            () => duration = Duration(minutes: minutes))),
                ]),
                TextButton.icon(
                    onPressed: () async {
                      final picked =
                          await pickReminderDuration(context, duration);
                      if (mounted && picked != null)
                        setState(() => duration = picked);
                    },
                    icon: const Icon(Icons.tune),
                    label: const Text('Custom delay')),
                Text(
                    'After ${duration.inMinutes} min ${duration.inSeconds % 60} sec'),
                if (widget.replacing)
                  const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text('This replaces your active word timer.')),
              ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, duration),
                child: Text(
                    widget.replacing ? 'Replace reminder' : 'Set reminder')),
          ]);
}

class ReminderWordPickerPage extends StatefulWidget {
  const ReminderWordPickerPage(
      {super.key, this.initialLevel = 'A1', this.controller, this.loadWords});
  final String initialLevel;
  final ReminderController? controller;
  final Future<List<OfflineWord>> Function()? loadWords;
  @override
  State<ReminderWordPickerPage> createState() => _ReminderWordPickerPageState();
}

class _ReminderWordPickerPageState extends State<ReminderWordPickerPage> {
  late String level =
      contentLevels.contains(widget.initialLevel) ? widget.initialLevel : 'A1';
  late Future<List<OfflineWord>> words;
  final search = TextEditingController();
  String query = '';
  bool opening = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => words = widget.loadWords?.call() ??
      loadOfflineVocabulary().then((deck) => deck.words);
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Choose a reminder word')),
      body: SafeArea(
          child: FutureBuilder<List<OfflineWord>>(
              future: words,
              builder: (context, snapshot) {
                final entries = (snapshot.data ?? <OfflineWord>[])
                    .where((word) =>
                        word.level == level &&
                        '${word.german} ${word.meaning}'
                            .toLowerCase()
                            .contains(query))
                    .toList();
                return CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                          child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(children: [
                                TextField(
                                    controller: search,
                                    decoration: const InputDecoration(
                                        labelText: 'Search German or English',
                                        prefixIcon: Icon(Icons.search),
                                        border: OutlineInputBorder()),
                                    onChanged: (value) => setState(() =>
                                        query = value.trim().toLowerCase())),
                                const SizedBox(height: 8),
                                Wrap(spacing: 6, children: [
                                  for (final entry in contentLevels)
                                    ChoiceChip(
                                        label: Text(entry),
                                        selected: level == entry,
                                        onSelected: (_) =>
                                            setState(() => level = entry))
                                ]),
                              ]))),
                      if (snapshot.hasError)
                        SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                                child: TextButton(
                                    onPressed: () => setState(_load),
                                    child: const Text('Retry loading words'))))
                      else if (!snapshot.hasData)
                        const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(child: CircularProgressIndicator()))
                      else if (entries.isEmpty)
                        const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(child: Text('No matching words.')))
                      else
                        SliverList(
                            delegate:
                                SliverChildBuilderDelegate((context, index) {
                          final word = entries[index];
                          return ListTile(
                              title: Text(word.german,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(word.meaning),
                              trailing: const Icon(Icons.add_alarm),
                              enabled: !opening,
                              onTap: () async {
                                setState(() => opening = true);
                                final saved = await showWordReminder(context,
                                    itemId: word.id,
                                    level: word.level,
                                    german: word.german,
                                    meaning: word.meaning,
                                    controller: widget.controller);
                                if (!mounted) return;
                                setState(() => opening = false);
                            if (saved) Navigator.pop(this.context);
                              });
                        }, childCount: entries.length)),
                    ]);
              })));
}
