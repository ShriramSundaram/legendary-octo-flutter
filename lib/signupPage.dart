import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:germanreminder/frontPage.dart';
import 'data/signup_validation.dart';
import 'data/google_account_sign_in.dart';
import 'google_account_button.dart';
import 'onboardingScreen.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage(
      {super.key, this.register, this.googleSignIn, this.onAuthenticated});
  final Future<void> Function(String email, String password)? register;
  final Future<bool> Function()? googleSignIn;
  final VoidCallback? onAuthenticated;
  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final emailAddress = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool _signingUp = false;
  bool _googleBusy = false;
  bool get _busy => _signingUp || _googleBusy;

  bool _obscureTextConfirmPassword = true;
  bool _obscureTextPassword = true;

  Future<void> _message(String title, String message) => showDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Close'))
              ]));

  Future<void> SignUp() async {
    if (_busy) return;
    final email = emailAddress.text.trim();
    final secret = password.text.trim();
    final validationError =
        signupInputError(email, secret, confirmPassword.text);
    if (validationError != null) {
      await _message('Check your details', validationError);
      return;
    }
    setState(() => _signingUp = true);
    try {
      final register = widget.register;
      if (register != null) {
        await register(email, secret);
      } else {
        await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: secret);
      }
      if (!mounted) return;
      await _message('Account created',
          'On the next screen, tap Send verification email, then open the link in your inbox.');
      if (mounted) goToFrontScreen(context);
    } catch (error) {
      if (mounted)
        await _message('Could not sign up', signupErrorMessage(error));
    } finally {
      if (mounted) setState(() => _signingUp = false);
    }
  }

  void goToFrontScreen(BuildContext context) {
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => FrontPage()));
  }

  @override
  void dispose() {
    emailAddress.dispose();
    password.dispose();
    confirmPassword.dispose();

    super.dispose();
  }

  Future<void> _continueWithGoogle() async {
    if (_busy) return;
    setState(() => _googleBusy = true);
    try {
      final signedIn = await (widget.googleSignIn ?? signInWithGoogle)();
      if (!mounted || !signedIn) return;
      if (widget.onAuthenticated != null) {
        widget.onAuthenticated!();
      } else {
        goToFrontScreen(context);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _googleBusy = false);
        await _message(
            'Could not sign in with Google', googleSignInErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  void _openLogin() => Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OnBoardingScreen(showLogin: true)));

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)));

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: Scaffold(
          backgroundColor: const Color(0xfffaf8ff),
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
              backgroundColor: const Color(0xfffaf8ff),
              title: const Text('Create an account'),
              leading: IconButton(
                  tooltip: 'Back to log in',
                  onPressed: _busy ? null : _openLogin,
                  icon: const Icon(Icons.arrow_back))),
          body: SafeArea(
              child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(24),
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: AutofillGroup(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                const Align(
                                    alignment: Alignment.centerLeft,
                                    child: CircleAvatar(
                                        radius: 28,
                                        backgroundColor: Color(0xffeee7fa),
                                        child: Icon(Icons.auto_stories_rounded,
                                            color: Color(0xff6750a4),
                                            size: 30))),
                                const SizedBox(height: 18),
                                Text('Your German journey starts here.',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.w800)),
                                const SizedBox(height: 8),
                                const Text(
                                    'Choose Google or create an account with your email.',
                                    style: TextStyle(height: 1.4)),
                                const SizedBox(height: 24),
                                GoogleAccountButton(
                                    busy: _googleBusy,
                                    onPressed:
                                        _busy ? null : _continueWithGoogle),
                                const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 20),
                                    child: Center(child: Text('or use email'))),
                                TextField(
                                    key: const Key('signup-email'),
                                    controller: emailAddress,
                                    enabled: !_busy,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    autocorrect: false,
                                    decoration: _decoration(
                                        'Email', Icons.email_outlined)),
                                const SizedBox(height: 18),
                                TextField(
                                    key: const Key('signup-password'),
                                    controller: password,
                                    enabled: !_busy,
                                    obscureText: _obscureTextPassword,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.newPassword
                                    ],
                                    decoration: _decoration(
                                            'Password', Icons.lock_outline)
                                        .copyWith(
                                            helperText:
                                                'Use at least 6 characters.',
                                            helperMaxLines: 2,
                                            suffixIcon: IconButton(
                                                tooltip: _obscureTextPassword
                                                    ? 'Show password'
                                                    : 'Hide password',
                                                onPressed: _busy
                                                    ? null
                                                    : () => setState(() =>
                                                        _obscureTextPassword =
                                                            !_obscureTextPassword),
                                                icon: Icon(_obscureTextPassword
                                                    ? Icons.visibility
                                                    : Icons.visibility_off)))),
                                const SizedBox(height: 18),
                                TextField(
                                    key: const Key('signup-confirm-password'),
                                    controller: confirmPassword,
                                    enabled: !_busy,
                                    obscureText: _obscureTextConfirmPassword,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => SignUp(),
                                    autofillHints: const [
                                      AutofillHints.newPassword
                                    ],
                                    decoration: _decoration('Confirm password',
                                            Icons.lock_outline)
                                        .copyWith(
                                            suffixIcon: IconButton(
                                                tooltip:
                                                    _obscureTextConfirmPassword
                                                        ? 'Show confirmation'
                                                        : 'Hide confirmation',
                                                onPressed: _busy
                                                    ? null
                                                    : () => setState(() =>
                                                        _obscureTextConfirmPassword =
                                                            !_obscureTextConfirmPassword),
                                                icon: Icon(
                                                    _obscureTextConfirmPassword
                                                        ? Icons.visibility
                                                        : Icons
                                                            .visibility_off)))),
                                const SizedBox(height: 24),
                                FilledButton(
                                    key: const Key('signup-submit'),
                                    onPressed: _busy ? null : SignUp,
                                    style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xff6750a4),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 16)),
                                    child: Text(_signingUp
                                        ? 'Creating your account…'
                                        : 'Create account')),
                                const SizedBox(height: 12),
                                TextButton(
                                    onPressed: _busy ? null : _openLogin,
                                    child: const Text(
                                        'Already have an account? Log in')),
                              ]))))))));
}
