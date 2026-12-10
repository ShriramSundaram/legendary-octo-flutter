import 'package:flutter/material.dart';

/// A single, scrollable introduction to the same actions learners see on Home.
class WelcomeGuide extends StatelessWidget {
  const WelcomeGuide(
      {super.key, required this.onCreateAccount, required this.onLogin});

  final VoidCallback onCreateAccount, onLogin;

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xfffaf8ff),
      body: SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 8),
                            const Row(children: [
                              Icon(Icons.auto_stories_rounded,
                                  color: Color(0xff6750a4)),
                              SizedBox(width: 10),
                              Expanded(
                                  child: Text('German Reminder',
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700))),
                            ]),
                            const SizedBox(height: 24),
                            Text('Bring your German to life.',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineLarge
                                    ?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 12),
                            const Text(
                                'Discover new words, make sense of grammar and build sentences for real-life conversations.',
                                style: TextStyle(fontSize: 16, height: 1.5)),
                            const SizedBox(height: 24),
                            Text('How it works',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            const Text('Just 3 simple steps.'),
                            const SizedBox(height: 16),
                            _step(context,
                                number: '1',
                                icon: Icons.touch_app_rounded,
                                color: const Color(0xff6750a4),
                                background: const Color(0xffeee7fa),
                                title: 'Choose your practice',
                                body:
                                    'Pick your level, then choose Words, Grammar, Sentences or Conversations.'),
                            _step(context,
                                number: '2',
                                icon: Icons.psychology_rounded,
                                color: const Color(0xff216b57),
                                background: const Color(0xffe0f3ec),
                                title: 'Complete an activity',
                                body:
                                    'Reveal word meanings, fill grammar gaps, build sentences or choose conversation replies.'),
                            _step(context,
                                number: '3',
                                icon: Icons.celebration_rounded,
                                color: const Color(0xff855119),
                                background: const Color(0xffffefd9),
                                title: 'Finish and come back',
                                body:
                                    'Check your progress and tap Done for today. Set a word reminder when you want to practise later.'),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xff6750a4),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 16)),
                                onPressed: onCreateAccount,
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: const Text('Create an account')),
                            const SizedBox(height: 8),
                            TextButton(
                                onPressed: onLogin,
                                child: const Text(
                                    'Already have an account? Log in')),
                          ]))))));

  Widget _step(BuildContext context,
          {required String number,
          required IconData icon,
          required Color color,
          required Color background,
          required String title,
          required String body}) =>
      Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: background, borderRadius: BorderRadius.circular(22)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                  radius: 16,
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  child: Text(number,
                      style: const TextStyle(fontWeight: FontWeight.bold))),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(title,
                      style: TextStyle(
                          color: color,
                          fontSize: 18,
                          fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
              Icon(icon, color: color),
            ]),
            const SizedBox(height: 10),
            Text(body, style: const TextStyle(fontSize: 15, height: 1.4)),
          ]));
}
