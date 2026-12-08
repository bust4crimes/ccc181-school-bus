import 'dart:async';

import 'package:flutter/material.dart';

import 'bus_loading_screen.dart';

/// Minimum time an in-app bus loader stays visible so quick actions (storage
/// reads, cached data) do not flash the screen abruptly.
const Duration kBusLoadingMinimumDisplay = Duration(milliseconds: 700);

/// Runs [action] behind a full-screen [BusLoadingScreen] showing [message].
///
/// The overlay stays up for at least [minimumDisplay] or until [action]
/// finishes, whichever takes longer. The result (or error) of [action] is
/// passed back to the caller once the overlay is removed.
Future<T> runWithBusLoading<T>(
  BuildContext context, {
  String message = 'Loading...',
  Duration minimumDisplay = kBusLoadingMinimumDisplay,
  required Future<T> Function() action,
}) async {
  // A detached context cannot host a route; still perform the work.
  if (!context.mounted) {
    return action();
  }

  final navigator = Navigator.of(context, rootNavigator: true);
  final route = PageRouteBuilder<void>(
    opaque: true,
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) => BusLoadingScreen(message: message),
    transitionsBuilder: (_, animation, _, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );

  unawaited(navigator.push<void>(route));

  try {
    final minimum = Future<void>.delayed(minimumDisplay);
    try {
      final T result = await action();
      await minimum;
      return result;
    } catch (_) {
      // Keep the transition smooth even when the action fails.
      await minimum;
      rethrow;
    }
  } finally {
    if (navigator.mounted && route.isActive) {
      navigator.removeRoute(route);
    }
  }
}

/// Shows the bus animation briefly without running background work.
///
/// Useful for instant actions that still deserve a smooth transition, such as
/// opening the switch-account login form or navigating to Booking History.
Future<void> showBusLoadingTransition(
  BuildContext context, {
  String message = 'Loading...',
  Duration minimumDisplay = kBusLoadingMinimumDisplay,
}) {
  return runWithBusLoading<void>(
    context,
    message: message,
    minimumDisplay: minimumDisplay,
    action: () async {},
  );
}
