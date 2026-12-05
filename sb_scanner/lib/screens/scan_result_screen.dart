import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/scanner_store.dart';
import '../models/booking.dart';
import '../models/scan_result.dart';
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

  @override
  void initState() {
    super.initState();
    currentScanOut = widget.scanOut;
  }

  Future<void> _handleConfirmBoarding() async {
    final store = Provider.of<ScannerStore>(context, listen: false);
    final booking = currentScanOut.booking;
    if (booking == null) return;

    if (currentScanOut.trip?.hasEnded == true) {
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

    setState(() => _isConfirming = false);

    if (error != null) {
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

    // Refresh the scan result to show the updated (used) status.
    final refreshed = await store.scanReference(booking.reference);
    if (mounted && !store.offlineError) {
      setState(() {
        currentScanOut = refreshed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isValid = currentScanOut.result == ScanResult.valid;
    final isAlreadyUsed = currentScanOut.result == ScanResult.alreadyUsed;
    final booking = currentScanOut.booking;
    final trip = currentScanOut.trip;
    final tripEnded = trip?.hasEnded ?? false;
    final canConfirm = isValid && !tripEnded;

    String title;
    String description;
    Color color;
    IconData icon;

    if (tripEnded) {
      title = 'TRIP ENDED';
      description =
          'This trip has already ended. Scanning and boarding are no longer available.';
      color = AppColors.bad;
      icon = Icons.timer_off_outlined;
    } else {
      switch (currentScanOut.result) {
        case ScanResult.valid:
          title = 'VALID TICKET';
          description =
              'Student: ${booking?.studentName ?? 'Unknown'}\nReference: ${booking?.reference ?? 'N/A'}';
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
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 90),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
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
                      fontSize: 16,
                      color: AppColors.text,
                      height: 1.4,
                    ),
                  ),
                  if (trip != null) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    _infoRow('Trip', trip.scheduleTitle),
                    _infoRow('Route', '${trip.from} → ${trip.to}'),
                    _infoRow(
                      'Departure',
                      '${trip.dateLabel} · ${trip.timeLabel}',
                    ),
                    _infoRow(
                      'Booked',
                      '${trip.booked}/${trip.capacityInstance}',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 30),
            if (canConfirm)
              SizedBox(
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
              )
            else if (isAlreadyUsed)
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.ok.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Boarding Confirmed Successfully!',
                      style: TextStyle(
                        color: AppColors.ok,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Scan Next Ticket'),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Scan Again'),
                ),
              ),
            const SizedBox(height: 20),
            const Text(
              'Other scan outcomes: Valid, Not Found, Cancelled, Wrong Trip, Already Used, Expired, Trip Ended.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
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
