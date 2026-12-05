import 'package:flutter/material.dart';
import '../../widgets/login_gate.dart';
import 'available_trips_screen.dart';

/// Opens the trip-browsing flow after login or when the student is browsing.
Future<void> openBookingFlow(BuildContext context) async {
  final result = await ensureStudentLoggedInForBooking(
    context,
    allowBrowse: true,
  );
  if (!context.mounted) {
    return;
  }
  if (result == StudentLoginGateResult.loggedIn ||
      result == StudentLoginGateResult.browse) {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AvailableTripsScreen()),
    );
  }
}
