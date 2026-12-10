import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_widgets.dart';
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
            ClayButton(
              onPressed: () => _clearHistory(store),
              variant: ClayButtonVariant.outline,
              height: 36,
              child: const Text('Clear History'),
            ),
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
                Icons.history,
                size: 40,
                color: ClayColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Booking History',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: ClayColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Trips that have ended and cancelled will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ClayColors.muted),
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

  /// Human-friendly label for every terminal booking status. Cancelled and
  /// used/boarded tickets are shown alongside ended trips.
  String _statusLabel() {
    switch (booking.status) {
      case BookingStatus.cancelled:
        return 'Cancelled';
      case BookingStatus.used:
        return 'Used / Boarded';
      case BookingStatus.boarded:
        return 'Boarded';
      case BookingStatus.scanned:
        return 'Scanned';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.ended:
        return 'Ended';
      case BookingStatus.confirmed:
        return 'Ended';
    }
  }

  /// Cancelled and used/boarded tickets get a stronger red pill so they stand
  /// out from ordinary ended trips; everything else uses the muted pills.
  bool get _isAlertStatus =>
      booking.status == BookingStatus.cancelled ||
      booking.status == BookingStatus.used;

  @override
  Widget build(BuildContext context) {
    final statusLabel = _statusLabel();
    final alert = _isAlertStatus;
    return ClayCard(
      margin: const EdgeInsets.only(bottom: 16),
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
                  color: alert ? ClayColors.badTint : ClayColors.maroonTint,
                  borderRadius: BorderRadius.circular(ClayRadii.pill),
                ),
                child: Text(
                  statusLabel.toUpperCase(),
                  style: TextStyle(
                    color: alert ? ClayColors.bad : ClayColors.muted,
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
                color: ClayColors.muted,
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
          Text(
            _getTripStatusMessage(),
            style: TextStyle(color: ClayColors.muted, fontSize: 13),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Cancel'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getTripStatusMessage() {
    final status = booking.status;
    if (status == BookingStatus.cancelled) {
      return 'This booking has been cancelled.';
    }
    if (status == BookingStatus.used) {
      return 'This ticket has been used / boarded.';
    }
    if (status == BookingStatus.boarded) {
      return 'This ticket has been boarded.';
    }
    if (status == BookingStatus.scanned) {
      return 'This ticket has been scanned.';
    }
    if (status == BookingStatus.completed) {
      return 'This trip is completed.';
    }
    return 'This trip has ended.';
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
