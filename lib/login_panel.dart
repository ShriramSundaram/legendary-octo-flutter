import 'package:flutter/material.dart';
import 'google_account_button.dart';

/// A keyboard-aware layout shared by the login route and layout regression tests.
class LoginPanel extends StatelessWidget {
  const LoginPanel(
      {super.key,
      required this.email,
      required this.password,
      required this.obscurePassword,
      required this.onTogglePassword,
      required this.onLogin,
      required this.onSignup,
      required this.onForgotPassword,
      this.onGoogle,
      this.busy = false,
      this.googleBusy = false});
  final VoidCallback? onGoogle;
  final bool busy, googleBusy;
  final TextEditingController email, password;
  final bool obscurePassword;
  final VoidCallback onTogglePassword, onLogin, onSignup, onForgotPassword;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: const Color(0xfffaf8ff),
        resizeToAvoidBottomInset: true,
        body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
          // FrontPage can already consume the keyboard inset while resizing.
          final keyboardOpen = View.of(context).viewInsets.bottom > 0 ||
              MediaQuery.viewInsetsOf(context).bottom > 0;
          return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 48)
                          .clamp(0, double.infinity)),
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: AutofillGroup(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                if (!keyboardOpen) ...[
                                  Image.asset('assets/german.png',
                                      height: 120, fit: BoxFit.contain),
                                  const SizedBox(height: 24),
                                ],
                                Text('Welcome back',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                const Text('Log in to German Reminder'),
                                const SizedBox(height: 24),
                                if (onGoogle != null) ...[
                                  GoogleAccountButton(
                                      onPressed: busy ? null : onGoogle,
                                      busy: googleBusy),
                                  const SizedBox(height: 20),
                                  const Center(
                                      child: Text('or log in with email')),
                                  const SizedBox(height: 20),
                                ],
                                TextField(
                                    enabled: !busy,
                                    key: const Key('login-email'),
                                    controller: email,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    onEditingComplete: () =>
                                        FocusScope.of(context).nextFocus(),
                                    autofillHints: const [AutofillHints.email],
                                    autocorrect: false,
                                    decoration: const InputDecoration(
                                        labelText: 'Email',
                                        prefixIcon: Icon(Icons.email_outlined),
                                        border: OutlineInputBorder(
                                            borderRadius: BorderRadius.all(
                                                Radius.circular(16))))),
                                const SizedBox(height: 16),
                                TextField(
                                    enabled: !busy,
                                    key: const Key('login-password'),
                                    controller: password,
                                    obscureText: obscurePassword,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    autofillHints: const [
                                      AutofillHints.password
                                    ],
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) {
                                      if (!busy) onLogin();
                                    },
                                    decoration: InputDecoration(
                                        labelText: 'Password',
                                        prefixIcon:
                                            const Icon(Icons.lock_outline),
                                        border: const OutlineInputBorder(
                                            borderRadius: BorderRadius.all(
                                                Radius.circular(16))),
                                        suffixIcon: IconButton(
                                            onPressed:
                                                busy ? null : onTogglePassword,
                                            tooltip: obscurePassword
                                                ? 'Show password'
                                                : 'Hide password',
                                            icon: Icon(obscurePassword
                                                ? Icons.visibility
                                                : Icons.visibility_off)))),
                                Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                        onPressed:
                                            busy ? null : onForgotPassword,
                                        child: const Text('Forgot password?'))),
                                const SizedBox(height: 8),
                                FilledButton(
                                    onPressed: busy ? null : onLogin,
                                    style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16)),
                                    child: const Text('Log in')),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                    onPressed: busy ? null : onSignup,
                                    style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16)),
                                    child: const Text('Create an account')),
                              ]))))));
        })));
  }
}
