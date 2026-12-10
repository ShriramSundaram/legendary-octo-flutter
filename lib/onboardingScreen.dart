import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:germanreminder/forgetPasswordPage.dart';
import 'welcome_guide.dart';
import 'package:germanreminder/verifyEmailPage.dart';
import 'signupPage.dart';
import 'main.dart';
import 'login_panel.dart';
import 'data/google_account_sign_in.dart';
import 'frontPage.dart';

class OnBoardingScreen extends StatefulWidget {
  const OnBoardingScreen({super.key, this.showLogin = false});
  final bool showLogin;
  @override
  State<OnBoardingScreen> createState() => _OnBoardingScreen();
}

class _OnBoardingScreen extends State<OnBoardingScreen> {
  final EmailController = TextEditingController();
  final PasswordController = TextEditingController();

  bool _obscureText = true;
  bool _showLogin = false;
  bool _signingIn = false;
  bool _googleBusy = false;
  bool get _busy => _signingIn || _googleBusy;

  @override
  void initState() {
    super.initState();
    _showLogin = widget.showLogin;
  }

  Future<void> _continueWithGoogle() async {
    if (_busy) return;
    setState(() => _googleBusy = true);
    try {
      final signedIn = await signInWithGoogle();
      if (mounted && signedIn) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const FrontPage()));
      }
    } catch (error) {
      if (mounted) {
        setState(() => _googleBusy = false);
        await showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
                    title: const Text('Could not sign in with Google'),
                    content: Text(googleSignInErrorMessage(error)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Close'))
                    ]));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  void SignIn() async {
    if (_busy) return;
    if (EmailController.text.trim().isEmpty ||
        PasswordController.text.trim().isEmpty) {
      showDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
                title: Text('Error'),
                content: Text('Please enter both email and password'),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text('OK'),
                  )
                ],
              ));
      return;
    }

    setState(() => _signingIn = true);
    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
              email: EmailController.text.trim(),
              password: PasswordController.text.trim());

      // Reload user to get the latest emailVerified status
      await userCredential.user?.reload();
      final user = FirebaseAuth.instance.currentUser;
      if (!mounted) return;

      if (user != null && user.emailVerified) {
        // Navigate to main page on successful login
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => MyHomePage(title: 'German Reminder')));
      } else {
        // Navigate to verify email page
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => VerifyEmailPage()));
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String errorMessage = 'An error occurred. Please try again.';

      if (e.code == 'user-not-found') {
        errorMessage = 'No user found with this email';
      } else if (e.code == 'wrong-password') {
        errorMessage = 'Incorrect password';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email format';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled';
      }

      showDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
                title: Text('Login Failed'),
                content: Text(errorMessage),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text('Close'),
                  )
                ],
              ));
    } catch (e) {
      if (!mounted) return;
      showDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
                title: Text('Error'),
                content: Text('An unexpected error occurred'),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text('Close'),
                  )
                ],
              ));
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  @override
  void dispose() {
    EmailController.dispose();
    PasswordController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showLogin) {
      return LoginPanel(
          email: EmailController,
          password: PasswordController,
          obscurePassword: _obscureText,
          onTogglePassword: () => setState(() => _obscureText = !_obscureText),
          onLogin: SignIn,
          onGoogle: _continueWithGoogle,
          busy: _busy,
          googleBusy: _googleBusy,
          onSignup: () => goToSignUpPage(context),
          onForgotPassword: () => goToForgotPasswordPage(context));
    }
    return WelcomeGuide(
      onCreateAccount: () => goToSignUpPage(context),
      onLogin: () => setState(() => _showLogin = true),
    );
  }

  void goToSignUpPage(BuildContext context) {
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => SignUpPage()));
  }

  void goToForgotPasswordPage(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ForgetPasswordPage()));
  }
}
