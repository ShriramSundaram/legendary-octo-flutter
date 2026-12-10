import 'package:flutter/material.dart';

class GoogleAccountButton extends StatelessWidget {
  const GoogleAccountButton(
      {super.key, required this.onPressed, this.busy = false});
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xff1f1f1f),
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xff747775)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (busy)
          const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2))
        else
          Image.asset('assets/google_g.png',
              width: 20, height: 20, excludeFromSemantics: true),
        const SizedBox(width: 12),
        Flexible(
            child: Text(busy ? 'Connecting to Google…' : 'Continue with Google',
                textAlign: TextAlign.center)),
      ]));
}
