import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'data/account_deletion.dart';
import 'data/firebase_account_deletion.dart';
import 'frontPage.dart';
import 'account_deletion_request_page.dart';
import 'data/support_links.dart';

class AccountDeletionPage extends StatelessWidget {
  const AccountDeletionPage(
      {super.key,
      this.controller,
      this.accountEmail,
      this.clearDeviceData,
      this.links = const PlatformSupportLinks()});
  final AccountDeletionController? controller;
  final String? accountEmail;
  final Future<void> Function()? clearDeviceData;
  final SupportLinks links;
  @override
  Widget build(BuildContext context) {
    if (controller != null || accountDeletionBackendReady)
      return _AutomaticAccountDeletionPage(controller: controller);
    final user =
        accountEmail == null ? FirebaseAuth.instance.currentUser : null;
    return EmailDeletionRequestPage(
        accountEmail: accountEmail ?? user?.email ?? '',
        links: links,
        clearDeviceData: clearDeviceData ??
            (user == null
                ? null
                : () => clearLocalDeviceData(
                    FirebaseAccountDeletion(user.uid), user.uid)),
        onDeviceCleared: () {
          if (context.mounted &&
              user != null &&
              FirebaseAuth.instance.currentUser == null)
            Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const FrontPage()),
                (_) => false);
        });
  }
}

class _AutomaticAccountDeletionPage extends StatefulWidget {
  const _AutomaticAccountDeletionPage({this.controller});
  final AccountDeletionController? controller;
  @override
  State<_AutomaticAccountDeletionPage> createState() =>
      _AccountDeletionPageState();
}

class _AccountDeletionPageState extends State<_AutomaticAccountDeletionPage> {
  late final AccountDeletionController controller;
  final password = TextEditingController();
  @override
  void initState() {
    super.initState();
    controller = widget.controller ??
        AccountDeletionController(
            FirebaseAccountDeletion(FirebaseAuth.instance.currentUser!.uid),
            backendReady: accountDeletionBackendReady);
  }

  @override
  void dispose() {
    password.dispose();
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) => PopScope(
          canPop: !controller.busy,
          child: Scaffold(
              appBar: AppBar(title: const Text('Delete account')),
              body: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Delete your account and learning data',
                            style: TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        const Text(
                            'This permanently removes personal words, reviews, test results, missions, goals and profile preferences. Reminders on this device will be cancelled. '
                            'The server continues cleanup if the app closes. A minimal deletion checkpoint is kept temporarily to prevent old sessions recreating erased data.'),
                        const SizedBox(height: 16),
                        if (!controller.backendReady)
                          const Text(
                              'Account deletion is not enabled in this build. Your account and saved data are unchanged.'),
                        if (controller.backendReady)
                          TextField(
                              controller: password,
                              obscureText: true,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                  labelText: 'Confirm your password',
                                  border: OutlineInputBorder())),
                        const SizedBox(height: 16),
                        if (controller.error != null)
                          Text(controller.error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                        FilledButton(
                            onPressed: controller.busy ||
                                    !controller.backendReady
                                ? null
                                : () async {
                                    await controller.request(password.text);
                                    if (!context.mounted ||
                                        !controller.completed) return;
                                    Navigator.of(context).pushAndRemoveUntil(
                                        MaterialPageRoute(
                                            builder: (_) => const FrontPage()),
                                        (_) => false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Account deletion requested. Server cleanup will continue.')));
                                  },
                            child: Text(controller.busy
                                ? 'Requesting deletion…'
                                : 'Permanently delete account')),
                        TextButton(
                            onPressed: controller.busy
                                ? null
                                : () => Navigator.pop(context),
                            child: const Text('Keep my account')),
                      ])))));
}
