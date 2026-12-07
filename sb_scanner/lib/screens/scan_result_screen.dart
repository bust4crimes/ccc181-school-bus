import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/scanner_store.dart';
import '../models/booking.dart';
import '../models/scan_result.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';
import '../widgets/offline_notice_card.dart';

class ScanResultScreen extends StatefulWidget {
  final ScanOut scanOut;

  const ScanResultScreen({super.key, required this.scanOut});

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  late ScanOut currentScanOut;
  bool _isConfirming = false;

  /// True once this screen has successfully confirmed boarding for the ticket.
  /// The scan result is deliberately not re-fetched afterwards: a confirmed
  /// ticket is now "used", and re-scanning it would wrongly turn this success
  /// screen into an INVALID TICKET result.
  bool _boardingConfirmed = false;

  @override
  void initState() {
    super.initState();
    currentScanOut = widget.scanOut;
  }

  Future<void> _handleConfirmBoarding() async {
    final store = Provider.of<ScannerStore>(context, listen: false);
    final booking = currentScanOut.booking;
    if (booking == null) return;

    final selectedTrip = store.staffTrip;
    final ticketTripId = booking.tripId.isNotEmpty
        ? booking.tripId
        : (currentScanOut.trip ?? booking.trip)?.id;

    // Never confirm a ticket that belongs to a different trip than the one
    // the staff member is boarding for.
    if (selectedTrip != null &&
        ticketTripId != null &&
        ticketTripId != selectedTrip.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wrong trip: this ticket belongs to a different bus trip.',
          ),
          backgroundColor: AppColors.bad,
        ),
      );
      return;
    }

    if (currentScanOut.trip?.hasEnded == true ||
        selectedTrip?.hasEnded == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This trip has already ended. Boarding is no longer available.',
          ),
          backgroundColor: AppColors.bad,
        ),
      );
      return;
    }

    setState(() => _isConfirming = true);

    final error = await store.confirmBoarding(Booking.fromBookingOut(booking));

    if (!mounted) return;

    if (error != null) {
      setState(() => _isConfirming = false);
      if (store.offlineError) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            contentPadding: EdgeInsets.zero,
            backgroundColor: Colors.transparent,
            elevation: 0,
            content: OfflineNoticeCard(
              margin: EdgeInsets.zero,
              onRetry: () {
                Navigator.pop(ctx);
                _handleConfirmBoarding();
              },
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.bad),
        );
      }
      return;
    }

    setState(() {
      _isConfirming = false;
      _boardingConfirmed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<ScannerStore>(context);
    final selectedTrip = store.staffTrip;
    final booking = currentScanOut.booking;
    final ticketTrip = currentScanOut.trip ?? booking?.trip;
    final ticketTripId = (booking != null && booking.tripId.isNotEmpty)
        ? booking.tripId
        : ticketTrip?.id;

    final tripMatch =
        selectedTrip != null &&
        ticketTripId != null &&
        ticketTripId == selectedTrip.id;
    final tripMismatch =
        selectedTrip != null &&
        ticketTripId != null &&
        ticketTripId != selectedTrip.id;
    final tripEnded =
        (selectedTrip?.hasEnded ?? false) || (ticketTrip?.hasEnded ?? false);

    // Defensive: if the selected trip and the ticket's trip differ, show the
    // wrong-trip outcome even if the backend skipped matching.
    final result = tripMismatch ? ScanResult.wrongTrip : currentScanOut.result;
    final isValid = result == ScanResult.valid;
    final isAlreadyUsed = result == ScanResult.alreadyUsed;
    final confirmed = _boardingConfirmed;
    final canConfirm = isValid && !tripEnded && !confirmed;

    String title;
    String description;
    Color color;
    IconData icon;

    if (confirmed) {
      title = 'TICKET CONFIRMED SUCCESSFULLY';
      description = 'Boarding has been confirmed for this passenger.';
      color = AppColors.ok;
      icon = Icons.check_circle_rounded;
    } else if (tripEnded) {
      title = 'TRIP ENDED';
      description =
          'This trip has already ended. Scanning and boarding are no longer available.';
      color = AppColors.bad;
      icon = Icons.timer_off_outlined;
    } else if (result == ScanResult.wrongTrip) {
      title = 'WRONG TRIP';
      description =
          'This e-ticket belongs to a different bus trip. Do not board this passenger.';
      color = AppColors.bad;
      icon = Icons.wrong_location_outlined;
    } else {
      switch (result) {
        case ScanResult.valid:
          if (tripMatch) {
            title = 'TRIP MATCH CONFIRMED';
            description =
                'This e-ticket belongs to your selected trip. Confirm boarding below.';
          } else {
            title = 'VALID TICKET';
            description = selectedTrip == null
                ? 'Ticket verified. No trip is selected, so trip matching was not checked.'
                : 'Ticket verified.';
          }
          color = AppColors.ok;
          icon = Icons.check_circle_rounded;
          break;
        case ScanResult.notFound:
        case ScanResult.cancelled:
        case ScanResult.wrongTrip:
        case ScanResult.alreadyUsed:
        case ScanResult.expired:
          title = 'INVALID TICKET';
          description = currentScanOut.message;
          color = AppColors.bad;
          icon = Icons.error_outline;
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Result')),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100), // bottom padding for sticky bar
            child: Column(
              children: [
                Icon(icon, color: color, size: 64),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.text,
                          height: 1.3,
                        ),
                      ),
                      if (booking != null) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        _infoRow('Passenger', booking.studentName),
                        _infoRow('Student ID', booking.studentId),
                        _infoRow('Reference', booking.reference),
                        _infoRow(
                          'Ticket Status',
                          confirmed ? 'USED' : booking.status.toUpperCase(),
                        ),
                      ],
                      if (tripMismatch) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        _tripDetails(
                          'Ticket belongs to',
                          trip: ticketTrip,
                          fallbackId: ticketTripId,
                          color: AppColors.bad,
                        ),
                        const SizedBox(height: 8),
                        _tripDetails(
                          'You selected',
                          trip: selectedTrip,
                          fallbackId: selectedTrip.id,
                          color: AppColors.primary,
                        ),
                      ] else if (tripMatch) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        // Merged: green SELECTED TRIP card with "Trip matches your selection" as header
                        _tripDetails(
                          'Trip matches your selection',
                          trip: selectedTrip,
                          fallbackId: selectedTrip.id,
                          color: AppColors.ok,
                          isMatchBanner: true,
                        ),
                      ] else if (selectedTrip != null) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        _tripDetails(
                          'Selected trip',
                          trip: selectedTrip,
                          fallbackId: selectedTrip.id,
                          color: AppColors.primary,
                        ),
                      ] else if (ticketTrip != null) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        _matchNotice(
                          'No trip selected — trip match was not checked',
                          color: AppColors.muted,
                          icon: Icons.info_outline,
                        ),
                        const SizedBox(height: 8),
                        _tripDetails(
                          'Ticket trip',
                          trip: ticketTrip,
                          fallbackId: ticketTripId,
                          color: AppColors.primary,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Sticky bottom bar with action buttons
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: _buildActionButtons(canConfirm, confirmed, result, isAlreadyUsed),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool canConfirm, bool confirmed, ScanResult result, bool isAlreadyUsed) {
    if (canConfirm) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.ok,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          onPressed: _isConfirming ? null : _handleConfirmBoarding,
          child: _isConfirming
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Confirm Boarding'),
        ),
      );
    } else if (confirmed) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Scan Next Ticket'),
        ),
      );
    } else {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            result == ScanResult.wrongTrip || isAlreadyUsed
                ? 'Scan Next Ticket'
                : 'Scan Again',
          ),
        ),
      );
    }
  }

  Widget _matchNotice(
    String message, {
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tripDetails(
    String label, {
    required Trip? trip,
    required String? fallbackId,
    required Color color,
    bool isMatchBanner = false,
  }) {
    final title = trip?.scheduleTitle ?? (fallbackId ?? 'Unknown trip');
    final line = trip?.scheduleLine ?? '';
    final route = trip == null ? '' : '${trip.from} → ${trip.to}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isMatchBanner ? 0.1 : 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMatchBanner) ...[
            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: color, size: 18),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ] else ...[
            Text(
              label.toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            title,
            softWrap: true,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppColors.text,
            ),
          ),
          if (line.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              line,
              softWrap: true,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          if (route.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              route,
              softWrap: true,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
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
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}