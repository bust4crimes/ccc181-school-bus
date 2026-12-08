import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/app_theme.dart';
import '../../widgets/offline_notice_card.dart';
import '../../widgets/trip_header.dart';
import '../../widgets/bus_loading_overlay.dart';

/// Shows ended bookings that are no longer active. Trips can be hidden one at
/// a time or all at once; dismissals are persisted locally and never delete
/// the backend record.
class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = Provider.of<BookingStore>(context, listen: false);
      store.ensureHistoryLoaded();
      store.refreshAllBookings();
    });
  }

  Future<void> _clearHistory(BookingStore store) async {
    await runWithBusLoading<void>(context, action: store.clearEndedHistory);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Booking history cleared.')));
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    final bookings = store.historyBookings;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Booking History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (bookings.isNotEmpty)
            TextButton.icon(
              onPressed: () => _clearHistory(store),
              icon: const Icon(Icons.delete_sweep, size: 20),
              label: const Text('Clear History'),
              style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: bookings.isEmpty
          ? _EmptyHistory(store: store)
          : RefreshIndicator(
              onRefresh: () => store.refreshAllBookings(),
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: bookings.length,
                itemBuilder: (context, index) {
                  final booking = bookings[index];
                  return _HistoryBookingCard(
                    booking: booking,
                    onDismiss: () =>
                        store.dismissHistoryBooking(booking.reference),
                  );
                },
              ),
            ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  final BookingStore store;

  const _EmptyHistory({required this.store});

  @override
  Widget build(BuildContext context) {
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
                Icons.history,
                size: 40,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Booking History',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Trips that have ended will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryBookingCard extends StatelessWidget {
  final Booking booking;
  final VoidCallback onDismiss;

  const _HistoryBookingCard({required this.booking, required this.onDismiss});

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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'ENDED',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                key: Key('dismiss-history-${booking.reference}'),
                onPressed: onDismiss,
                icon: const Icon(Icons.close, size: 18),
                color: AppColors.muted,
                tooltip: 'Hide from history',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TripHeader(trip: booking.trip),
          const Divider(height: 30),
          _row('Reference', booking.reference),
          _row('Passenger', booking.studentName),
          _row('Student ID', booking.studentId),
          const SizedBox(height: 16),
          const Text(
            'This trip has ended.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.qr_code, size: 18),
                label: const Text('View E-Ticket'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Cancel'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
