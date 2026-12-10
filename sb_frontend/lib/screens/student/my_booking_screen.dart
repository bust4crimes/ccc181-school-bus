import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_widgets.dart';
import '../../widgets/offline_notice_card.dart';
import '../../widgets/trip_header.dart';
import 'booking_flow.dart';
import 'my_eticket_screen.dart';

class MyBookingScreen extends StatefulWidget {
  const MyBookingScreen({super.key});

  @override
  State<MyBookingScreen> createState() => _MyBookingScreenState();
}

class _MyBookingScreenState extends State<MyBookingScreen> {
  String? _lastStudentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = Provider.of<BookingStore>(context, listen: false);
      _lastStudentId = store.studentId;
      store.refreshAllBookings();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = Provider.of<BookingStore>(context, listen: false);
    final id = store.studentId;
    if (_lastStudentId == null) {
      _lastStudentId = id;
      return;
    }
    if (id != _lastStudentId) {
      // The account changed while this tab was alive: reload from the
      // backend instead of showing the previous student's booking.
      _lastStudentId = id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Provider.of<BookingStore>(context, listen: false).refreshAllBookings();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    // Only active bookings are shown here; ended trips move to Booking
    // History. Cancelled and used/boarded bookings are excluded.
    final bookings = store.activeBookings;

    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (store.errorMessage != null && store.offlineError) ...[
                OfflineNoticeCard(
                  onRetry: store.isLoading
                      ? null
                      : () => store.refreshAllBookings(),
                ),
                const SizedBox(height: 16),
              ],
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: ClayColors.maroonTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.bookmark_border,
                  size: 40,
                  color: ClayColors.bad,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Booking Found',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ClayColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'You have not booked any school bus trip yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ClayColors.muted),
              ),
              const SizedBox(height: 24),
              ClayButton(
                onPressed: () async {
                  await openBookingFlow(context);
                },
                variant: ClayButtonVariant.primary,
                height: 54,
                child: const Text('Book a Trip'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => store.refreshAllBookings(),
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount:
            bookings.length + 1, // +1 for the "Book a Trip" button at the end
        itemBuilder: (context, index) {
          if (index == bookings.length) {
            // "Book a Trip" button at the bottom
            return Column(
              children: [
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ClayButton(
                    onPressed: () async {
                      await openBookingFlow(context);
                    },
                    variant: ClayButtonVariant.primary,
                    height: 56,
                    child: const Text('Book a Trip'),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            );
          }

          final booking = bookings[index];
          final isConfirmed = booking.status == BookingStatus.confirmed;
          final hasStarted = booking.trip.hasStarted;
          final hasEnded = booking.trip.hasEnded;

          // Determine if E-Ticket can be viewed (only confirmed, non-ended trips)
          final canViewETicket = isConfirmed && !hasEnded && !hasStarted;

          // Determine if Cancel button should appear (only confirmed, not started, not ended)
          final canCancel = isConfirmed && !hasStarted && !hasEnded;

          return _BookingCard(
            booking: booking,
            isConfirmed: isConfirmed,
            hasStarted: hasStarted,
            hasEnded: hasEnded,
            canViewETicket: canViewETicket,
            canCancel: canCancel,
          );
        },
      ),
    );
  }

}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  final bool isConfirmed;
  final bool hasStarted;
  final bool hasEnded;
  final bool canViewETicket;
  final bool canCancel;

  const _BookingCard({
    required this.booking,
    required this.isConfirmed,
    required this.hasStarted,
    required this.hasEnded,
    required this.canViewETicket,
    required this.canCancel,
  });

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TripHeader(
            trip: booking.trip,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isConfirmed
                    ? ClayColors.primarySoft
                    : ClayColors.badTint,
                borderRadius: BorderRadius.circular(ClayRadii.pill),
              ),
              child: Text(
                booking.status.name.toUpperCase(),
                style: TextStyle(
                  color: isConfirmed ? ClayColors.primary : ClayColors.bad,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const Divider(height: 30),
          _row('Reference', booking.reference),
          _row('Passenger', booking.studentName),
          _row('Student ID', booking.studentId),
          const SizedBox(height: 16),
          Text(
            hasEnded
                ? 'This trip has ended.'
                : hasStarted
                ? 'Trip has started. Cancellation is no longer available.'
                : 'Cancel before the departure time to release your spot.',
            style: const TextStyle(color: ClayColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              if (canViewETicket)
                ClayButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => Scaffold(
                          appBar: AppBar(
                            title: const Text('E-Ticket'),
                            backgroundColor: ClayColors.surface,
                          ),
                          body: SafeArea(
                            child: MyETicketScreen(
                              initialBookingReference: booking.reference,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  variant: ClayButtonVariant.outline,
                  height: 44,
                  child: const Text('View E-Ticket'),
                ),
              if (canCancel)
                ClayButton(
                  onPressed: () {
                    showClayBottomSheet<void>(
                      context: context,
                      builder: (ctx) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Are you sure you want to cancel this booking?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: ClayColors.text,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Your spot will be released immediately.',
                              style: TextStyle(color: ClayColors.muted),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: ClayButton(
                                onPressed: () async {
                                  final store = context.read<BookingStore>();
                                  final error = await store.cancel(
                                    booking.reference,
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        error ??
                                            'Booking cancelled. Your spot has been released.',
                                      ),
                                    ),
                                  );
                                },
                                variant: ClayButtonVariant.danger,
                                height: 54,
                                child: const Text('Cancel Booking'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Keep Booking'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  variant: ClayButtonVariant.danger,
                  height: 44,
                  child: const Text('Cancel'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: ClayColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              softWrap: true,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: ClayColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
