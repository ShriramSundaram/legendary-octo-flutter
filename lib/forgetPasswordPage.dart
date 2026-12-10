import 'dart:async';
import 'package:flutter/material.dart';
import 'data/password_reset.dart';

class ForgetPasswordPage extends StatefulWidget {
  const ForgetPasswordPage({super.key, this.controller});
  final PasswordResetController? controller;
  @override
  State<ForgetPasswordPage> createState() => _ForgetPasswordPageState();
}

class _ForgetPasswordPageState extends State<ForgetPasswordPage> {
  final emailAddress = TextEditingController();
  late final PasswordResetController controller;
  Timer? ticker;
  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? PasswordResetController.current();
    controller.addListener(_changed);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {}); // Countdown only; never sends a request.
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ticker?.cancel();
    controller.removeListener(_changed);
    if (widget.controller == null) controller.dispose();
    emailAddress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Forgot password')),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.mark_email_read_outlined, size: 64),
                        const SizedBox(height: 24),
                        Text('Reset your password',
                            style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 12),
                        const Text(
                            'Enter the same email address you used to sign up.'),
                        const SizedBox(height: 20),
                        TextField(
                            controller: emailAddress,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            enabled: !controller.busy,
                            decoration: const InputDecoration(
                                labelText: 'Email address',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                            onPressed: controller.busy || controller.wait > 0
                                ? null
                                : () => controller.request(emailAddress.text),
                            icon: const Icon(Icons.email_outlined),
                            label: Text(controller.busy
                                ? 'Requesting…'
                                : controller.wait > 0
                                    ? 'Request again in ${controller.wait}s'
                                    : 'Request reset email')),
                        if (controller.message != null) ...[
                          const SizedBox(height: 20),
                          Semantics(
                              liveRegion: true,
                              child: Text(controller.message!)),
                        ],
                        const SizedBox(height: 20),
                        const Text(
                            'No email? Check Spam/Junk, blocked senders and mailbox storage. '
                            'Search for germanreminderapp and allow the sender if it was filtered. '
                            'Use the most recent reset link.'),
                        const SizedBox(height: 12),
                        TextButton(
                            onPressed: controller.busy
                                ? null
                                : () => Navigator.maybePop(context),
                            child: const Text('Back to sign in')),
                      ])))));
}
