import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/booking_store.dart';
import '../screens/student/student_login_screen.dart';

enum StudentLoginGateResult { loggedIn, browse, cancelled }

enum StudentLoginChoice { login, browse, cancel }

/// Blocks booking for unauthenticated students and lets them log in first.
/// Returns [StudentLoginGateResult.loggedIn] when a session now exists.
Future<StudentLoginGateResult> ensureStudentLoggedInForBooking(
  BuildContext context, {
  bool allowBrowse = false,
}) async {
  final store = Provider.of<BookingStore>(context, listen: false);
  if (store.isLoggedIn) {
    return StudentLoginGateResult.loggedIn;
  }

  final choice = await showDialog<StudentLoginChoice>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log in first'),
      content: const Text(
        'Please log in first to book a trip. Use your Name and ID Number.',
      ),
      actions: [
        if (allowBrowse)
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, StudentLoginChoice.browse),
            child: const Text('Browse Trips'),
          ),
        TextButton(
          onPressed: () =>
              Navigator.pop(dialogContext, StudentLoginChoice.cancel),
          child: const Text('Not Now'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(dialogContext, StudentLoginChoice.login),
          child: const Text('Log In'),
        ),
      ],
    ),
  );

  if (choice == StudentLoginChoice.browse) {
    return StudentLoginGateResult.browse;
  }
  if (choice != StudentLoginChoice.login) {
    return StudentLoginGateResult.cancelled;
  }
  if (!context.mounted) {
    return StudentLoginGateResult.cancelled;
  }
  final loggedIn = await openStudentLogin(context);
  return loggedIn
      ? StudentLoginGateResult.loggedIn
      : StudentLoginGateResult.cancelled;
}

/// Opens the Name + ID Number login screen and returns whether it succeeded.
Future<bool> openStudentLogin(
  BuildContext context, {
  String? initialName,
  String? initialId,
  String? message,
}) async {
  final result = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => StudentLoginScreen(
        message: message,
        initialName: initialName,
        initialId: initialId,
      ),
    ),
  );
  return result == true;
}
