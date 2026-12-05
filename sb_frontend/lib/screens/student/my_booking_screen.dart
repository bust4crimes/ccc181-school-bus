import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/app_theme.dart';
import '../../widgets/offline_notice_card.dart';
import '../../widgets/trip_header.dart';
import 'booking_flow.dart';
import 'available_trips_screen.dart';

class MyBookingScreen extends StatefulWidget {
  final VoidCallback onNavigateToTicket;

  const MyBookingScreen({super.key, required this.onNavigateToTicket});

  @override
  State<MyBookingScreen> createState() => _MyBookingScreenState();
}

class _MyBookingScreenState extends State<MyBookingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<BookingStore>(context, listen: false).refreshActiveBooking();
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    final booking = store.current;

    if (booking == null) {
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
                      : () => store.refreshCurrentBooking(),
                ),
                const SizedBox(height: 16),
              ],
              const Icon(
                Icons.bookmark_border,
                size: 80,
                color: AppColors.muted,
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

    final isConfirmed = booking.status == BookingStatus.confirmed;
    final hasStarted = booking.trip.hasStarted;
    final hasEnded = booking.trip.hasEnded;
    final isUsed = booking.status == BookingStatus.used;
    final isCancelled = booking.status == BookingStatus.cancelled;

    return RefreshIndicator(
      onRefresh: () => store.refreshActiveBooking(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (store.errorMessage != null)
              if (store.offlineError)
                OfflineNoticeCard(
                  onRetry: store.isLoading
                      ? null
                      : () => store.refreshCurrentBooking(),
                )
              else
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.badTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.bad),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.bad),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          store.errorMessage!,
                          style: const TextStyle(color: AppColors.bad),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.bad),
                        onPressed: () => store.clearError(),
                      ),
                    ],
                  ),
                ),
            const Text(
              'My Booking',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 16),
            Container(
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isConfirmed
                            ? AppColors.bg
                            : (isUsed || isCancelled
                                  ? AppColors.badTint
                                  : AppColors.badTint),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        booking.status.name.toUpperCase(),
                        style: TextStyle(
                          color: isConfirmed
                              ? AppColors.primary
                              : AppColors.bad,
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
                        : isUsed
                        ? 'This trip has been completed.'
                        : isCancelled
                        ? 'This booking has been cancelled.'
                        : 'Cancel before the departure time to release your spot.',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: widget.onNavigateToTicket,
              child: const Text('View E-Ticket'),
            ),
            const SizedBox(height: 12),
            if (isConfirmed && !hasStarted && !hasEnded)
              OutlinedButton(
                onPressed: store.isLoading
                    ? null
                    : () {
                        showModalBottomSheet(
                          context: context,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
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
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.bad,
                                    ),
                                    onPressed: store.isLoading
                                        ? null
                                        : () async {
                                            final error = await store.cancel();
                                            if (ctx.mounted) Navigator.pop(ctx);
                                            if (context.mounted) {
                                              if (error != null) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(error),
                                                  ),
                                                );
                                              } else {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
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
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.bad,
                  side: const BorderSide(color: AppColors.bad),
                ),
                child: const Text('Cancel Booking'),
              ),
            if (isCancelled) ...[
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AvailableTripsScreen(),
                    ),
                  );
                },
                child: const Text('Book Another Trip'),
              ),
            ],
          ],
        ),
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
