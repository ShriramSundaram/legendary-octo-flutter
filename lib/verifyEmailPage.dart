import 'dart:async';
import 'package:flutter/material.dart';
import 'data/email_verification.dart';
import 'frontPage.dart';
import 'main.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key, this.controller, this.verifiedBuilder});
  final EmailVerificationController? controller;
  final WidgetBuilder? verifiedBuilder;

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage>
    with WidgetsBindingObserver {
  late final EmailVerificationController controller;
  Timer? ticker;
  bool leaving = false;
  String? signOutError;

  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? EmailVerificationController.current();
    controller.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    // UI countdown only: this timer makes no Firebase requests.
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !controller.verified) setState(() {});
    });
  }

  void _changed() {
    if (controller.verified) ticker?.cancel();
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !leaving) {
      unawaited(controller.check());
    }
  }

  Future<void> _backToSignIn() async {
    if (leaving || controller.busy) return;
    setState(() => leaving = true);
    try {
      await controller.account.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const FrontPage()), (_) => false);
    } catch (_) {
      if (mounted)
        setState(() => signOutError = 'Could not sign out. Please retry.');
    } finally {
      if (mounted) setState(() => leaving = false);
    }
  }

  @override
  void dispose() {
    ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller.removeListener(_changed);
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (controller.verified) {
      return widget.verifiedBuilder?.call(context) ??
          MyHomePage(title: 'German Reminder');
    }
    final disabled = leaving || controller.busy;
    return Scaffold(
        appBar: AppBar(
            title: const Text('Verify email'),
            automaticallyImplyLeading: false),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(Icons.mark_email_unread_outlined,
                              size: 72),
                          const SizedBox(height: 24),
                          Text('One more step',
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 12),
                          Text('Verify ${controller.email} to continue.'),
                          const SizedBox(height: 12),
                          const Text(
                              'Request an email below, open the latest verification link in your inbox or spam folder, then return here. If you already have an email, use that link first.'),
                          if (controller.message != null) ...[
                            const SizedBox(height: 20),
                            Semantics(
                                liveRegion: true,
                                child: Text(controller.message!)),
                          ],
                          const SizedBox(height: 24),
                          FilledButton.icon(
                              onPressed: disabled || controller.sendWait > 0
                                  ? null
                                  : controller.send,
                              icon: const Icon(Icons.email_outlined),
                              label: Text(controller.sending
                                  ? 'Sending…'
                                  : controller.sendWait > 0
                                      ? 'Send again in ${controller.sendWait}s'
                                      : 'Send verification email')),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                              onPressed: disabled || controller.checkWait > 0
                                  ? null
                                  : controller.check,
                              icon: const Icon(Icons.check_circle_outline),
                              label: Text(controller.checking
                                  ? 'Checking…'
                                  : controller.checkWait > 0
                                      ? 'Check again in ${controller.checkWait}s'
                                      : 'I’ve verified my email')),
                          const SizedBox(height: 12),
                          TextButton(
                              onPressed: disabled ? null : _backToSignIn,
                              child: Text(leaving
                                  ? 'Signing out…'
                                  : 'Back to sign in')),
                          if (signOutError != null) Text(signOutError!),
                        ])))));
  }
}
