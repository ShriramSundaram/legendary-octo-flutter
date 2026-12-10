import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'data/privacy_runtime.dart';
import 'data/support_links.dart';

class PrivacySettings extends StatefulWidget {
  const PrivacySettings({super.key});
  @override
  State<PrivacySettings> createState() => _PrivacySettingsState();
}

class _PrivacySettingsState extends State<PrivacySettings> {
  String? error;
  Future<void> openPolicy() async {
    if (!await const PlatformSupportLinks().openPrivacyPolicy() && mounted)
      setState(() =>
          error = 'Open the privacy policy in your browser: $privacyPolicyUrl');
  }

  Future<void> update(bool usage, bool diagnostics) async {
    try {
      await PrivacyRuntime.controller
          .apply(usage: usage, diagnostics: diagnostics);
      if (mounted) setState(() => error = null);
    } catch (_) {
      if (mounted)
        setState(() => error =
            'Could not update optional data settings. Collection remains off until consent is applied.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!PrivacyRuntime.enabled) return const SizedBox.shrink();
    final c = PrivacyRuntime.controller;
    return AnimatedBuilder(
        animation: c,
        builder: (context, _) => Card(
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Privacy and diagnostics',
                          style: Theme.of(context).textTheme.titleMedium),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Optional usage statistics'),
                          subtitle: const Text(
                              'Help improve learning flows. No email, personal vocabulary or audio is added to events.'),
                          value: c.usage,
                          onChanged:
                              c.busy ? null : (v) => update(v, c.diagnostics)),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Crash diagnostics'),
                          subtitle: const Text(
                              'Send technical crash reports to Firebase. Optional; cloud saving works without it.'),
                          value: c.diagnostics,
                          onChanged: c.busy ? null : (v) => update(c.usage, v)),
                      if (error != null) Text(error!),
                      TextButton(
                          onPressed: openPolicy,
                          child: const Text('Privacy policy')),
                      const ExpansionTile(
                          title: Text('How your data is used'),
                          children: [
                            Padding(
                                padding: EdgeInsets.all(12),
                                child: Text(
                                    'Learning sessions, answers, review schedules, goals and your chosen level are saved privately to your Firebase account for recovery. '
                                    'Only uploaded changes can be recovered after reinstalling. Profile photos stay on this device. '
                                    'Optional usage statistics record learning actions and counts. Crash diagnostics include technical/device information; Dart error messages are sanitized. '
                                    'Both options are off by default and can be withdrawn here. Advertising consent is always disabled. '
                                    'Firebase and Google Analytics process optional reports under their service privacy policies; account deletion and optional-report retention are separate.')),
                          ]),
                      if (kDebugMode && c.diagnostics)
                        TextButton(
                            onPressed: () => c.report(
                                StateError('Controlled test'),
                                StackTrace.current,
                                fatal: true),
                            child: const Text('Send test diagnostic')),
                    ]))));
  }
}
