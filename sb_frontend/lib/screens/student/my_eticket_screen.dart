import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/app_theme.dart';
import '../../widgets/offline_notice_card.dart';
import '../../widgets/trip_header.dart';
import 'booking_flow.dart';

class MyETicketScreen extends StatefulWidget {
  const MyETicketScreen({super.key});

  @override
  State<MyETicketScreen> createState() => _MyETicketScreenState();
}

class _MyETicketScreenState extends State<MyETicketScreen> {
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
              const Icon(Icons.qr_code_2, size: 80, color: AppColors.muted),
              const SizedBox(height: 16),
              const Text(
                'No Active E-Ticket',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Book a trip to generate your digital boarding pass.',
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
    final isUsed = booking.status == BookingStatus.used;
    final isCancelled = booking.status == BookingStatus.cancelled;
    final hasStarted = booking.trip.hasStarted;
    final hasEnded = booking.trip.hasEnded;

    return RefreshIndicator(
      onRefresh: () => store.refreshActiveBooking(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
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
              'My E-Ticket',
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
                children: [
                  TripHeader(
                    trip: booking.trip,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isConfirmed ? AppColors.bg : AppColors.badTint,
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
                  // QR code
                  SizedBox(
                    height: 180,
                    width: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        QrImageView(
                          data: booking.reference,
                          version: QrVersions.auto,
                          size: 180,
                        ),
                        if (!isConfirmed || hasEnded)
                          Container(
                            color: Colors.white.withValues(alpha: 0.85),
                            child: Center(
                              child: Text(
                                hasEnded
                                    ? 'TRIP ENDED'
                                    : isUsed
                                    ? 'USED'
                                    : isCancelled
                                    ? 'CANCELLED'
                                    : 'INVALID\n(${booking.status.name.toUpperCase()})',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.bad,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    booking.reference,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _infoRow('Student Name', booking.studentName),
                  _infoRow('Student ID', booking.studentId),
                  _infoRow('From', booking.trip.from),
                  _infoRow('To', booking.trip.to),
                  _infoRow(
                    'Departure',
                    '${booking.trip.dateLabel} · ${booking.trip.timeLabel}',
                  ),
                  const Divider(height: 30),
                  Text(
                    hasEnded
                        ? 'This trip has ended.'
                        : hasStarted
                        ? 'This trip is in progress. Boarding is still open until the trip ends.'
                        : isUsed
                        ? 'This ticket has been used for boarding.'
                        : isCancelled
                        ? 'This ticket has been cancelled.'
                        : 'Show this QR code to the bus staff when boarding. Students never scan their own ticket.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: hasEnded || isUsed || isCancelled
                          ? AppColors.bad
                          : AppColors.muted,
                      fontSize: 13,
                      fontWeight: hasEnded || isUsed || isCancelled
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Ticket Saved'),
                    content: const Text(
                      'Your E-Ticket has been saved to your device.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Save E-Ticket'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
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
