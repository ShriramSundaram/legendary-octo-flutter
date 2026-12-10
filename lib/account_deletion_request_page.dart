import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/support_links.dart';

class EmailDeletionRequestPage extends StatefulWidget {
  const EmailDeletionRequestPage(
      {super.key,
      required this.accountEmail,
      this.links = const PlatformSupportLinks(),
      this.clearDeviceData,
      this.onDeviceCleared});
  final String accountEmail;
  final SupportLinks links;
  final Future<void> Function()? clearDeviceData;
  final VoidCallback? onDeviceCleared;
  @override
  State<EmailDeletionRequestPage> createState() =>
      _EmailDeletionRequestPageState();
}

class _EmailDeletionRequestPageState extends State<EmailDeletionRequestPage> {
  bool busy = false;
  String? message;
  String get body => deletionRequestBody(widget.accountEmail);
  Future<void> _copyRequest() async {
    try {
      await Clipboard.setData(ClipboardData(
          text:
              'To: $supportEmail\nSubject: German Reminder account deletion request\n\n$body'));
      if (mounted)
        setState(() => message =
            'Request copied. Paste it into your email app and send it to $supportEmail.');
    } catch (_) {
      if (mounted)
        setState(() => message =
            'Could not copy the request. Email $supportEmail from your registered address and ask to delete your account.');
    }
  }

  Future<void> _clearDevice() async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                scrollable: true,
                title: const Text('Remove data from this device?'),
                content: const Text(
                    'This stops this account’s reminders, removes its local saved data and signs it out. '
                    'Unsynced progress will be lost. This does not delete the cloud account or send a deletion request. Send your email request first.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Remove local data'))
                ]));
    if (confirmed != true || !mounted || busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await widget.clearDeviceData!();
      if (!mounted) return;
      setState(() => message =
          'Local data removed. Cloud account deletion still needs your verified email request.');
      widget.onDeviceCleared?.call();
    } catch (_) {
      if (mounted)
        setState(() => message =
            'Could not finish local cleanup. Check that the same account is signed in, then retry. Your cloud account has not been deleted.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _compose() async {
    setState(() {
      busy = true;
      message = null;
    });
    var opened = false;
    try {
      opened = await widget.links.composeDeletionEmail(body);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      busy = false;
      message = opened
          ? 'Email app opened. Review and send the request there. Your account has not been deleted.'
          : 'Could not open an email app. Copy the request below and send it to $supportEmail.';
    });
  }

  Future<void> _link(bool privacy) async {
    var opened = false;
    try {
      opened = privacy
          ? await widget.links.openPrivacyPolicy()
          : await widget.links.openDeletionHelp();
    } catch (_) {}
    if (!mounted || opened) return;
    setState(() => message = 'Open this address in your browser: '
        '${privacy ? privacyPolicyUrl : deletionHelpUrl}');
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy,
      child: Scaffold(
          appBar: AppBar(title: const Text('Request account deletion')),
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('You control your learning data',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 12),
                    const Text(
                        'Send a deletion request to our support address. '
                        'Requests are processed manually after verifying account ownership.'),
                    const SizedBox(height: 12),
                    const Text(
                        'Deletion covers your sign-in account, personal words, learning history, '
                        'review schedules, saved tests and missions, goals and cloud preferences.'),
                    const SizedBox(height: 12),
                    const Text(
                        'Send from your registered account email. Never send your password or verification codes. '
                        'If you cannot access that address, explain this so support can arrange verification.'),
                    const SizedBox(height: 12),
                    const SelectableText(supportEmail),
                    const SizedBox(height: 12),
                    const Text(
                        'Opening an email draft does not submit a request or delete anything. '
                        'You must send the email. Support will confirm when verified cleanup is complete. '
                        'A deletion marker prevents other installations uploading erased progress again. '
                        'Stop active reminders using the timer before uninstalling. '
                        'Locally cached data on another offline device is not remotely wiped; '
                        'uninstalling the app clears its local app data under your device settings.'),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                        onPressed: busy ? null : _compose,
                        icon: const Icon(Icons.mail_outline),
                        label: Text(busy
                            ? 'Opening email…'
                            : 'Prepare deletion email')),
                    OutlinedButton.icon(
                        onPressed: busy ? null : _copyRequest,
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Copy email request')),
                    if (message != null)
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: SelectableText(message!)),
                    const SizedBox(height: 8),
                    TextButton(
                        onPressed: busy ? null : () => _link(false),
                        child: const Text('Deletion help outside the app')),
                    TextButton(
                        onPressed: busy ? null : () => _link(true),
                        child: const Text('Privacy policy')),
                    if (widget.clearDeviceData != null) ...[
                      const Divider(),
                      const Text(
                          'After sending your request, you can also remove this account’s data from this device. Your cloud account remains until support completes verified deletion.'),
                      const SizedBox(height: 8),
                      OutlinedButton(
                          onPressed: busy ? null : _clearDevice,
                          child: const Text('Clear device data and sign out')),
                    ],
                  ]))));
}
