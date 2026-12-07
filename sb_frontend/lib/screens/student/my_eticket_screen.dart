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
  /// Optional initial booking reference to scroll to when opening from MyBookingScreen.
  final String? initialBookingReference;

  const MyETicketScreen({super.key, this.initialBookingReference});

  @override
  State<MyETicketScreen> createState() => _MyETicketScreenState();
}

class _MyETicketScreenState extends State<MyETicketScreen> {
  String? _lastStudentId;
  late PageController _pageController;
  int _currentPage = 0;
  bool _initialJumpApplied = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = Provider.of<BookingStore>(context, listen: false);
      _lastStudentId = store.studentId;
      store.refreshAllBookings();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
      // backend instead of showing the previous student's e-ticket.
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

  List<Booking> _getConfirmedBookings(BookingStore store) {
    // Ended trips can no longer be boarded, so keep them out of the
    // e-ticket carousel. They remain visible in My Booking history.
    return store.allBookings
        .where((b) => b.status == BookingStatus.confirmed && !b.trip.hasEnded)
        .toList();
  }

  int? _findInitialPage(List<Booking> confirmedBookings) {
    if (widget.initialBookingReference != null) {
      final index = confirmedBookings.indexWhere(
        (b) => b.reference == widget.initialBookingReference,
      );
      if (index >= 0) return index;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    final confirmedBookings = _getConfirmedBookings(store);

    // Jump once to the requested booking (from My Booking) after the list
    // first becomes available. Never re-jump on later rebuilds so swiping
    // back to page 0 is not overridden.
    if (!_initialJumpApplied && confirmedBookings.isNotEmpty) {
      final target = _findInitialPage(confirmedBookings);
      // When a specific booking was requested, wait for the refresh to
      // surface it instead of locking onto page 0 before it arrives.
      if (widget.initialBookingReference == null || target != null) {
        _initialJumpApplied = true;
        final page = target ?? 0;
        if (page > 0) {
          _currentPage = page;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_pageController.hasClients) {
              _pageController.jumpToPage(page);
            }
          });
        }
      }
    }

    // If the list shrank (for example, the open trip just ended), keep the
    // page indicator and controller within the remaining tickets.
    if (confirmedBookings.isNotEmpty &&
        _currentPage >= confirmedBookings.length) {
      final lastPage = confirmedBookings.length - 1;
      _currentPage = lastPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(lastPage);
        }
      });
    }

    if (confirmedBookings.isEmpty) {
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
                  Icons.qr_code_2,
                  size: 40,
                  color: AppColors.bad,
                ),
              ),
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

    return RefreshIndicator(
      onRefresh: () => store.refreshAllBookings(),
      child: Column(
        children: [
          // Header with page indicator
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                const Text(
                  'My E-Ticket',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                if (confirmedBookings.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_currentPage + 1} of ${confirmedBookings.length}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // PageView for swiping between tickets
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: confirmedBookings.length,
              onPageChanged: (page) {
                setState(() {
                  _currentPage = page;
                });
              },
              itemBuilder: (context, index) {
                final booking = confirmedBookings[index];
                return _ETicketPage(
                  booking: booking,
                  store: store,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ETicketPage extends StatelessWidget {
  final Booking booking;
  final BookingStore store;

  const _ETicketPage({required this.booking, required this.store});

  @override
  Widget build(BuildContext context) {
    final isConfirmed = booking.status == BookingStatus.confirmed;
    final isUsed = booking.status == BookingStatus.used;
    final isCancelled = booking.status == BookingStatus.cancelled;
    final hasStarted = booking.trip.hasStarted;
    final hasEnded = booking.trip.hasEnded;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (store.errorMessage != null)
            if (store.offlineError)
              OfflineNoticeCard(
                onRetry: store.isLoading
                    ? null
                    : () => store.refreshAllBookings(),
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
          const SizedBox(height: 20),
        ],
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
