import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_widgets.dart';
import '../../widgets/trip_header.dart';
import '../student_main_scaffold.dart';

class BookingConfirmationScreen extends StatelessWidget {
  /// The booking returned by the create-booking response. When omitted (for
  /// example in tests) the store's most recent created booking is used.
  final Booking? booking;

  const BookingConfirmationScreen({super.key, this.booking});

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    final booking = this.booking ?? store.lastCreatedBooking ?? store.current;
    final studentName = booking?.studentName ?? store.studentName ?? '';
    final studentId = booking?.studentId ?? store.studentId ?? '';
    final reference = booking?.reference ?? '';
    final hasReference = reference.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: ClayColors.ok,
              size: 80,
            ),
            const SizedBox(height: 16),
            const Text(
              'Your spot is reserved.\nYou\'re all set.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: ClayColors.text,
              ),
            ),
            const SizedBox(height: 24),
            ClayCard(
              boxShadow: ClayShadows.cardShadow,
              child: Column(
                children: [
                  const Text(
                    'Booking Reference',
                    style: TextStyle(color: ClayColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasReference
                        ? reference
                        : BookingStore.pendingReferenceLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: hasReference ? 22 : 16,
                      fontWeight: hasReference
                          ? FontWeight.bold
                          : FontWeight.w600,
                      fontStyle: hasReference
                          ? FontStyle.normal
                          : FontStyle.italic,
                      color: hasReference
                          ? ClayColors.primary
                          : ClayColors.muted,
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
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          studentName,
                          textAlign: TextAlign.left,
                          softWrap: true,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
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
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            studentId,
                            textAlign: TextAlign.left,
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (booking != null) ...[
                    const SizedBox(height: 16),
                    TripHeader(trip: booking.trip),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your e-ticket is ready and saved under My E-Ticket.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ClayColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ClayButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentMainScaffold(
                      initialTab: 2,
                      initialETicketReference: booking?.reference,
                    ),
                  ),
                  (route) => false,
                );
              },
              variant: ClayButtonVariant.primary,
              height: 54,
              child: const Text('View E-Ticket'),
            ),
            const SizedBox(height: 12),
            ClayButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const StudentMainScaffold(initialTab: 0),
                  ),
                  (route) => false,
                );
              },
              variant: ClayButtonVariant.outline,
              height: 54,
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
