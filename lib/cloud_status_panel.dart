import 'package:flutter/material.dart';
import 'data/cloud_runtime.dart';
import 'data/cloud_sync.dart';
import 'saved_learning_page.dart';

class CloudRecoveryGate extends StatelessWidget {
  const CloudRecoveryGate(
      {super.key, required this.child, required this.onSignOut});
  final Widget child;
  final VoidCallback onSignOut;
  @override
  Widget build(BuildContext context) {
    if (!LearningCloudRuntime.enabled) return child;
    return ValueListenableBuilder<CloudSyncEngine?>(
        valueListenable: LearningCloudRuntime.active,
        builder: (context, engine, _) {
          if (engine == null)
            return ValueListenableBuilder<String?>(
                valueListenable: LearningCloudRuntime.problem,
                builder: (context, error, _) => Scaffold(
                    body: Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: error == null
                                ? const CircularProgressIndicator()
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        Text(error),
                                        TextButton(
                                            onPressed: () =>
                                                LearningCloudRuntime.bind(
                                                    LearningCloudRuntime.uid),
                                            child: const Text(
                                                'Retry saved learning')),
                                        TextButton(
                                            onPressed: onSignOut,
                                            child:
                                                const Text('Back to sign in')),
                                      ])))));
          return AnimatedBuilder(
              animation: engine,
              builder: (context, _) {
                if (engine.usable &&
                    engine.errorCode != 'account-deletion-pending')
                  return child;
                return Scaffold(
                    appBar: AppBar(title: const Text('Restore your learning')),
                    body: Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (engine.status == CloudStatus.restoring)
                                    const CircularProgressIndicator(),
                                  const SizedBox(height: 20),
                                  Text(engine.errorCode ==
                                          'account-deletion-pending'
                                      ? 'Account deletion is in progress. Learning uploads have been stopped.'
                                      : 'We need a connection to check your saved progress before starting on this device. Your cloud data will not be replaced by an empty account.'),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                      onPressed: () => engine.sync(),
                                      child: const Text('Retry cloud restore')),
                                  TextButton(
                                      onPressed: onSignOut,
                                      child: const Text('Back to sign in')),
                                ]))));
              });
        });
  }
}

class CloudStatusPanel extends StatefulWidget {
  const CloudStatusPanel({super.key});
  @override
  State<CloudStatusPanel> createState() => _CloudStatusPanelState();
}

class _CloudStatusPanelState extends State<CloudStatusPanel>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
      LearningCloudRuntime.active.value?.sync();
  }

  @override
  Widget build(BuildContext context) {
    if (!LearningCloudRuntime.enabled) return const SizedBox.shrink();
    return ValueListenableBuilder<CloudSyncEngine?>(
        valueListenable: LearningCloudRuntime.active,
        builder: (context, engine, _) {
          if (engine == null) return const SizedBox.shrink();
          return AnimatedBuilder(
              animation: engine,
              builder: (context, _) {
                final synced =
                    engine.status == CloudStatus.synced && engine.pending == 0;
                final label = synced
                    ? 'Synced to your account'
                    : engine.status == CloudStatus.restoring
                        ? 'Checking cloud progress…'
                        : engine.status == CloudStatus.saving
                            ? 'Saving to cloud…'
                            : engine.status == CloudStatus.failed
                                ? 'Could not recover cloud progress. Saved data has been kept. Please retry.'
                                : 'Waiting for connection · ${engine.pending} changes saved on this device';
                return Card(
                    child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Cloud saving',
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Row(children: [
                                Icon(synced
                                    ? Icons.cloud_done_outlined
                                    : Icons.cloud_sync_outlined),
                                const SizedBox(width: 10),
                                Expanded(child: Text(label))
                              ]),
                              if (!synced)
                                const Text(
                                    'Keep the app installed until Synced appears. Unsynced changes cannot be recovered after uninstalling.'),
                              TextButton.icon(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const SavedLearningPage())),
                                  icon: const Icon(Icons.history),
                                  label: const Text('Saved learning sessions')),
                              Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                      onPressed: () => engine.sync(),
                                      child: Text(
                                          synced ? 'Sync now' : 'Retry sync'))),
                            ])));
              });
        });
  }
}
