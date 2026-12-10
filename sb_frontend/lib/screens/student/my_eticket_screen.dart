import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../data/booking_store.dart';
import '../../models/booking.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_widgets.dart';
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
        Provider.of<BookingStore>(context, listen: false).refreshAllBookings();
      });
    }
  }

  List<Booking> _getConfirmedBookings(BookingStore store) {
    // Ended trips can no longer be boarded, so keep them out of the
    // e-ticket carousel. They remain visible in My Booking history.
    // Only confirmed bookings on trips that have not ended are shown as active e-tickets.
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
                  Icons.qr_code_2,
                  size: 40,
                  color: ClayColors.bad,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Active E-Ticket',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ClayColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Book a trip to generate your digital boarding pass.',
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
                    color: ClayColors.text,
                  ),
                ),
                const Spacer(),
                if (confirmedBookings.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: const BoxDecoration(
                      color: ClayColors.primarySoft,
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                    ),
                    child: Text(
                      '${_currentPage + 1} of ${confirmedBookings.length}',
                      style: const TextStyle(
                        color: ClayColors.primary,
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
                return _ETicketPage(booking: booking, store: store);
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
    final isBoarded = booking.status == BookingStatus.boarded;
    final isScanned = booking.status == BookingStatus.scanned;
    final isCompleted = booking.status == BookingStatus.completed;
    final hasStarted = booking.trip.hasStarted;
    final hasEndedTrip = booking.trip.hasEnded;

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
                  color: ClayColors.badTint,
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: ClayColors.bad),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        store.errorMessage!,
                        style: const TextStyle(color: ClayColors.bad),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: ClayColors.bad),
                      onPressed: () => store.clearError(),
                    ),
                  ],
                ),
              ),
          ClayCard(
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
                // QR code inside a clean high-contrast white frame.
                SizedBox(
                  height: 180,
                  width: 180,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                          boxShadow: [ClayShadows.soft],
                        ),
                        alignment: Alignment.center,
                        child: QrImageView(
                          data: booking.reference,
                          version: QrVersions.auto,
                          size: 158,
                        ),
                      ),
                      if (!isConfirmed || hasEndedTrip)
                        Container(
                          color: Colors.white.withValues(alpha: 0.85),
                          child: Center(
                            child: Text(
                              hasEndedTrip
                                  ? 'TRIP ENDED'
                                  : isUsed
                                  ? 'USED'
                                  : isCancelled
                                  ? 'CANCELLED'
                                  : isBoarded
                                  ? 'BOARDED'
                                  : isScanned
                                  ? 'SCANNED'
                                  : isCompleted
                                  ? 'COMPLETED'
                                  : 'INVALID\n(${booking.status.name.toUpperCase()})',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ClayColors.bad,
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
                    color: ClayColors.text,
                  ),
                ),
                const SizedBox(height: 16),
                _infoRow('Student Name', booking.studentName),
                _infoRow('Student ID', booking.studentId),
                _infoRow('From', booking.trip.from),
                _infoRow('To', booking.trip.to),
                _stackedInfoRow(
                  'Departure',
                  booking.trip.dateLabel,
                  booking.trip.timeLabel,
                ),
                const Divider(height: 30),
                Text(
                  hasEndedTrip
                      ? 'This trip has ended.'
                      : hasStarted
      ? 'This trip is in progress. Boarding is still open until the trip ends.'
      : isUsed
      ? 'This ticket has been used for boarding.'
      : isCancelled
      ? 'This ticket has been cancelled.'
      : isBoarded
      ? 'This ticket has been boarded.'
      : isScanned
      ? 'This ticket has been scanned.'
      : isCompleted
      ? 'This trip is completed.'
      : 'Show this QR code to the bus staff when boarding. Students never scan their own ticket.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: hasEndedTrip || isUsed || isCancelled || isBoarded || isScanned || isCompleted
                        ? ClayColors.bad
                        : ClayColors.muted,
                    fontSize: 13,
                    fontWeight: hasEndedTrip || isUsed || isCancelled || isBoarded || isScanned || isCompleted
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ClayButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => ClayDialog(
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
            variant: ClayButtonVariant.primary,
            height: 54,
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

  /// Two-line right-aligned value: [top] (date) above [bottom] (time).
  Widget _stackedInfoRow(String label, String top, String bottom) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: ClayColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  top,
                  textAlign: TextAlign.right,
                  softWrap: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ClayColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bottom,
                  textAlign: TextAlign.right,
                  softWrap: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: ClayColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
