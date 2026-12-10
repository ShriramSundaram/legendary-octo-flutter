import 'package:flutter/material.dart';

/// Session completion returns to the authenticated Home route, including when
/// the activity was opened through Learn or another saved-session screen.
class LearningSessionNavigation {
  static final _homes = Expando<VoidCallback>('learning homes');

  static void registerHome(Route<dynamic> route, VoidCallback onHome) =>
      _homes[route] = onHome;

  static void unregisterHome(Route<dynamic> route) => _homes[route] = null;

  static void finish(BuildContext context) {
    VoidCallback? onHome;
    Navigator.of(context).popUntil((route) {
      onHome = _homes[route];
      return onHome != null || route.isFirst;
    });
    onHome?.call();
  }
}
