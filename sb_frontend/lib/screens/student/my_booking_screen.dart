import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/app_theme.dart';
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
        Provider.of<BookingStore>(
          context,
          listen: false,
        ).refreshAllBookings();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    // Only confirmed bookings are shown in My Booking; cancelled and used
    // bookings are hidden.
    final bookings = store.allBookings
        .where((b) => b.status == BookingStatus.confirmed)
        .toList();

    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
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
                  color: AppColors.maroonTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.bookmark_border,
                  size: 40,
                  color: AppColors.bad,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Booking Found',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'You have not booked any school bus trip yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  await openBookingFlow(context);
                },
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
        itemCount: bookings.length + 1, // +1 for the "Book a Trip" button at the end
        itemBuilder: (context, index) {
          if (index == bookings.length) {
            // "Book a Trip" button at the bottom
            return Column(
              children: [
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await openBookingFlow(context);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Book a Trip'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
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

          return _BookingCard(
            booking: booking,
            isConfirmed: isConfirmed,
            hasStarted: hasStarted,
            hasEnded: hasEnded,
            onViewETicket: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(
                      title: const Text('E-Ticket'),
                      backgroundColor: Colors.white,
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
            onCancel: isConfirmed && !hasStarted && !hasEnded
                ? () => _showCancelDialog(context, store, booking.reference)
                : null,
          );
        },
      ),
    );
  }

  Future<void> _showCancelDialog(
    BuildContext context,
    BookingStore store,
    String reference,
  ) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your spot will be released immediately.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.bad),
                onPressed: store.isLoading
                    ? null
                    : () async {
                        final error = await store.cancel(reference);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Booking cancelled. Your spot has been released.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                child: store.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Cancel Booking'),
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
  }
}

class _BookingCard extends StatelessWidget {
  final Booking booking;
  final bool isConfirmed;
  final bool hasStarted;
  final bool hasEnded;
  final VoidCallback onViewETicket;
  final VoidCallback? onCancel;

  const _BookingCard({
    required this.booking,
    required this.isConfirmed,
    required this.hasStarted,
    required this.hasEnded,
    required this.onViewETicket,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TripHeader(
            trip: booking.trip,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isConfirmed ? AppColors.bg : AppColors.badTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                booking.status.name.toUpperCase(),
                style: TextStyle(
                  color: isConfirmed ? AppColors.primary : AppColors.bad,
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
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              if (isConfirmed && !hasStarted && !hasEnded)
                OutlinedButton.icon(
                  onPressed: onViewETicket,
                  icon: const Icon(Icons.qr_code, size: 18),
                  label: const Text('View E-Ticket'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                  ),
                ),
              if (onCancel != null)
                OutlinedButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Cancel'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.bad,
                    side: const BorderSide(color: AppColors.bad),
                  ),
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
          Text(label, style: const TextStyle(color: AppColors.muted)),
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
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
