import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/booking_store.dart';
import '../screens/student/student_login_screen.dart';
import '../theme/app_theme.dart';

enum StudentLoginGateResult { loggedIn, browse, cancelled }

enum StudentLoginChoice { login, browse, cancel }

/// Waits for the persisted session to finish restoring before deciding whether
/// a student is signed in. Prevents a false login prompt on a cold start while
/// SharedPreferences is still being read.
Future<bool> _hasStudentSession(BookingStore store) async {
  if (!store.sessionRestored) {
    await store.restoreSession();
  }
  return store.isLoggedIn;
}

/// Blocks booking for unauthenticated students and lets them log in first.
/// Returns [StudentLoginGateResult.loggedIn] when a session now exists.
Future<StudentLoginGateResult> ensureStudentLoggedInForBooking(
  BuildContext context, {
  bool allowBrowse = false,
}) async {
  final store = Provider.of<BookingStore>(context, listen: false);
  if (await _hasStudentSession(store)) {
    return StudentLoginGateResult.loggedIn;
  }
  if (!context.mounted) {
    return StudentLoginGateResult.cancelled;
  }

  final choice = await showDialog<StudentLoginChoice>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log in first'),
      content: const Text(
        'Please log in first to book a trip. Use your First Name, Last Name, '
        'and ID Number.',
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(dialogContext, StudentLoginChoice.cancel),
          child: const Text('Not Now'),
        ),
        if (allowBrowse)
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, StudentLoginChoice.browse),
            child: const Text('Browse Trips'),
          ),
        FilledButton(
          key: const Key('login-first-dialog-log-in'),
          onPressed: () =>
              Navigator.pop(dialogContext, StudentLoginChoice.login),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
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

/// Prompts for login before a student-only action such as viewing My Booking
/// or My E-Ticket. Returns true when the student is signed in afterwards.
Future<bool> ensureStudentLoggedIn(
  BuildContext context, {
  String title = 'Log in first',
  String message = 'Please log in first to continue.',
}) async {
  final store = Provider.of<BookingStore>(context, listen: false);
  if (await _hasStudentSession(store)) {
    return true;
  }
  if (!context.mounted) {
    return false;
  }

  final shouldLogin = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Not Now'),
        ),
        FilledButton(
          key: const Key('login-prompt-dialog-log-in'),
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Log In'),
        ),
      ],
    ),
  );

  if (shouldLogin != true || !context.mounted) {
    return false;
  }
  return openStudentLogin(context);
}

/// Opens the First Name + Last Name + ID Number login screen and returns
/// whether it succeeded.
Future<bool> openStudentLogin(
  BuildContext context, {
  String? initialFirstName,
  String? initialLastName,
  String? initialName,
  String? initialId,
  String? message,
}) async {
  final result = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => StudentLoginScreen(
        message: message,
        initialFirstName: initialFirstName,
        initialLastName: initialLastName,
        initialName: initialName,
        initialId: initialId,
      ),
    ),
  );
  return result == true;
}
