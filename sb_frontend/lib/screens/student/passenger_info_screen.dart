import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../models/trip.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_widgets.dart';
import '../../widgets/trip_header.dart';
import '../../widgets/bus_loading_overlay.dart';
import '../../screens/student/booking_confirmation_screen.dart';
import '../../screens/student/student_login_screen.dart';

class PassengerInfoScreen extends StatefulWidget {
  final Trip trip;

  const PassengerInfoScreen({super.key, required this.trip});

  @override
  State<PassengerInfoScreen> createState() => _PassengerInfoScreenState();
}

class _PassengerInfoScreenState extends State<PassengerInfoScreen> {
  late final TextEditingController nameController;
  late final TextEditingController idController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    idController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Always pre-fill from the currently logged-in student session so the
    // passenger details follow the active account and never use fallback
    // values.
    final store = Provider.of<BookingStore>(context, listen: false);
    nameController.text = store.studentName ?? '';
    idController.text = store.studentId ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    idController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    // The confirmation preview belongs to the selected trip and the signed-in
    // student only. Never read store.current here: it may be a booking from an
    // earlier trip (and its reference must not be shown before confirmation).
    final studentName = store.studentName ?? '';
    final studentId = store.studentId ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Passenger Information'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Confirm Booking?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F191C),
              ),
            ),
            const SizedBox(height: 24),
            ClayCard(
              child: Column(
                children: [
                  const Text(
                    'Booking Reference',
                    style: TextStyle(color: ClayColors.muted),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    BookingStore.pendingReferenceLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                      color: ClayColors.muted,
                    ),
                  ),
                  const Divider(height: 30),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Passenger:',
                        style: TextStyle(color: ClayColors.muted),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        studentName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  if (studentId.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Student ID:',
                          style: TextStyle(color: ClayColors.muted),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          studentId,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          softWrap: true,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  TripHeader(trip: widget.trip),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Please review your booking details before confirming.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ClayColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ClayButton(
              onPressed: () async {
                if (!context.mounted) return;
                // Show bus loading overlay and create the booking
                final result = await runWithBusLoading<String?>(
                  context,
                  message: 'Booking your spot...',
                  action: () async {
                    final s = context.read<BookingStore>();
                    // Always book for the active session and selected trip.
                    return s.book(
                      widget.trip,
                      s.studentName ?? '',
                      s.studentId ?? '',
                    );
                  },
                );
                if (!context.mounted) return;
                if (result == null) {
                  // Booking succeeded - show the reference returned by the
                  // create-booking response for this exact trip.
                  final created = context
                      .read<BookingStore>()
                      .lastCreatedBooking;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BookingConfirmationScreen(booking: created),
                    ),
                  );
                } else {
                  // Booking failed - show error, keep current state
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Booking failed: $result')),
                  );
                }
              },
              variant: ClayButtonVariant.primary,
              height: 54,
              child: const Text('Confirm Booking'),
            ),
            const SizedBox(height: 8),
            ClayButton(
              onPressed: () {
                if (!context.mounted) return;
                // Navigate to student login, preserving the pending selected trip
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentLoginScreen(
                      initialFirstName: store.studentName ?? '',
                      initialLastName: '',
                      initialId: store.studentId ?? '',
                    ),
                  ),
                );
              },
              variant: ClayButtonVariant.secondary,
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.swap_vert, size: 20),
                  SizedBox(width: 8),
                  Text('Switch Student Account'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'You\'re reserving a spot, not a specific physical seat.',
                style: TextStyle(
                  color: ClayColors.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
