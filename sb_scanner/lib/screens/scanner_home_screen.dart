import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../data/scanner_store.dart';
import '../models/trip.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';
import '../widgets/offline_notice_card.dart';
import 'scan_result_screen.dart';
import 'select_trip_screen.dart';
import 'scan_history_screen.dart';

/// Passwordless scanner home. Opens straight into the QR scanner — no login,
/// no PIN. The staff member picks the trip they are staffing before scanning,
/// so each e-ticket can be matched against that trip. Days with no trips at
/// all fall back to general verification.
class ScannerHomeScreen extends StatefulWidget {
  const ScannerHomeScreen({super.key});

  @override
  State<ScannerHomeScreen> createState() => _ScannerHomeScreenState();
}

class _ScannerHomeScreenState extends State<ScannerHomeScreen> {
  /// Brief pause before the camera is restarted after a result screen closes,
  /// giving the staff member time to move the previous QR code out of frame.
  static const Duration _scanResumeDelay = Duration(milliseconds: 900);

  /// The same QR code is ignored for this long after a result screen closes.
  /// mobile_scanner resets its "no duplicates" state on stop/start, so without
  /// this the still-visible code would immediately trigger a second scan.
  static const Duration _duplicateScanWindow = Duration(seconds: 4);

  late final MobileScannerController _scannerController;
  bool _isProcessingScan = false;
  bool _isLeaving = false;
  String? _lastScannedReference;
  DateTime? _lastScannedAt;
  final TextEditingController _manualRefController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _isLeaving = true;
    _scannerController.dispose();
    _manualRefController.dispose();
    super.dispose();
  }

  Future<void> _stopCamera() async {
    try {
      await _scannerController.stop();
    } catch (_) {
      // Camera may already be stopped or unavailable; nothing to do here.
    }
  }

  /// Leaves the scanner and returns to the trip selection screen.
  ///
  /// Stops the camera before popping so no camera preview is left behind, and
  /// suppresses any in-flight camera restart after we have left. Falls back to
  /// replacing the route when the scanner is the only route in the stack
  /// (e.g. mounted directly as the app home in tests).
  Future<void> _leaveScanner() async {
    if (_isLeaving) return;
    _isLeaving = true;
    await _stopCamera();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (context) => const SelectTripScreen()),
      );
    }
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessingScan || _isLeaving) return;

    String? rawValue;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        rawValue = value;
        break;
      }
    }
    if (rawValue == null) return;

    // Ignore the same code while it is still in view after a result screen
    // closes. This is what prevents one camera frame from firing two scans.
    final lastScannedAt = _lastScannedAt;
    if (rawValue == _lastScannedReference &&
        lastScannedAt != null &&
        DateTime.now().difference(lastScannedAt) < _duplicateScanWindow) {
      return;
    }

    await _beginScan(rawValue);
  }

  /// Locks the scanner, stops the camera, runs the scan, and only re-arms
  /// detection after the result screen has been dismissed. Shared by QR
  /// detection and manual reference entry so both paths behave the same.
  Future<void> _beginScan(String reference) async {
    if (_isProcessingScan || _isLeaving) return;

    _isProcessingScan = true;
    _lastScannedReference = reference;
    try {
      await _stopCamera();
      if (!mounted) return;
      await _runScan(reference);
    } finally {
      if (mounted) {
        await Future<void>.delayed(_scanResumeDelay);
      }
      if (mounted) {
        _lastScannedAt = DateTime.now();
        // Re-arm detection before starting the camera so a different ticket
        // presented immediately after Scan Next Ticket is not missed.
        _isProcessingScan = false;
        try {
          await _scannerController.start();
        } catch (_) {}
      } else {
        _isProcessingScan = false;
      }
    }
  }

  Future<void> _runScan(String reference) async {
    final store = Provider.of<ScannerStore>(context, listen: false);
    final staffTrip = store.staffTrip;
    // Restore the older behavior: when trips are available the staff member
    // must select the trip they are staffing so ticket/trip matching can run.
    // General verification is only allowed when no trips exist at all.
    if (staffTrip == null && store.trips.isNotEmpty) {
      _promptPickTrip();
      return;
    }
    if (staffTrip != null && staffTrip.hasEnded) {
      _showTripEndedMessage();
      return;
    }
    while (mounted) {
      final result = await store.scanReference(reference);
      if (!mounted) return;

      if (store.offlineError) {
        final shouldRetry = await _showOfflineDialog();
        if (shouldRetry == true) {
          continue;
        }
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ScanResultScreen(scanOut: result),
        ),
      );
      return;
    }
  }

  void _showTripEndedMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'This trip has already ended. Scanning and boarding are no longer available.',
        ),
        backgroundColor: ClayColors.bad,
      ),
    );
  }

  void _promptPickTrip() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Select the bus trip you are staffing first.'),
        backgroundColor: ClayColors.bad,
      ),
    );
    _leaveScanner();
  }

  Future<bool?> _showOfflineDialog() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OfflineNoticeCard(
              margin: EdgeInsets.zero,
              onRetry: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ClayButton(
                variant: ClayButtonVariant.primary,
                height: 44,
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Back to Scanner'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showManualEntrySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter Reference Manually',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: ClayColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Type the booking reference shown on the student\'s e-ticket.',
              style: TextStyle(color: ClayColors.muted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ClayTextField(
              controller: _manualRefController,
              decoration: const InputDecoration(
                labelText: 'Booking Reference (e.g. SB-261231 0090)',
                prefixIcon: Icon(Icons.edit_outlined, color: ClayColors.muted),
              ),
              onFieldSubmitted: (value) {
                final ref = value.trim();
                if (ref.isEmpty) return;
                Navigator.pop(ctx);
                _beginScan(ref);
              },
            ),
            const SizedBox(height: 16),
            ClayButton(
              variant: ClayButtonVariant.primary,
              height: 44,
              onPressed: () {
                final ref = _manualRefController.text.trim();
                if (ref.isEmpty) return;
                Navigator.pop(ctx);
                _beginScan(ref);
              },
              child: const Text('Verify Reference'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<ScannerStore>(context);
    final trip = store.staffTrip;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to trip selection',
          onPressed: () {
            _leaveScanner();
          },
        ),
        title: const Text('Scan E-Ticket'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_off, color: ClayColors.primary),
            onPressed: () => _scannerController.toggleTorch(),
            tooltip: 'Toggle Torch',
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz, color: ClayColors.primary),
            onPressed: () {
              _leaveScanner();
            },
            tooltip: 'Change Trip',
          ),
          ClayButton(
            variant: ClayButtonVariant.outline,
            height: 32,
            onPressed: () => _navigateToHistory(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.history_rounded,
                    size: 15,
                    color: Color(0xFFD81E68),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'History',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Color(0xFF1F191C),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (trip != null)
              ClayCard(
                padding: const EdgeInsets.all(16),
                child: _buildUnifiedTripCard(store, trip),
              )
            else
              ClayContainer(
                padding: const EdgeInsets.all(16),
                color: ClayColors.surface,
                borderRadius: 20,
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: ClayColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: const Text(
                        'No trip selected — general mode. '
                        'Tickets are verified without trip matching.',
                        style: TextStyle(color: ClayColors.text, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            if (trip != null && trip.hasEnded)
              ClayContainer(
                padding: const EdgeInsets.all(12),
                color: ClayColors.badTint,
                borderRadius: 16,
                child: const Row(
                  children: [
                    Icon(Icons.timer_off_outlined, color: ClayColors.bad),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Trip Ended — this trip has already ended. Scanning and boarding are blocked.',
                        style: TextStyle(
                          color: ClayColors.bad,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: ClayContainer(
                color: ClayColors.surface,
                borderRadius: 24,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: _handleBarcode,
                        errorBuilder: (context, error, child) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.camera_alt_outlined,
                                  size: 64,
                                  color: Colors.white54,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Camera unavailable\n(${error.errorCode.name})',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ClayButton(
                                  variant: ClayButtonVariant.primary,
                                  height: 40,
                                  onPressed: () => _scannerController.start(),
                                  child: const Text('Retry Camera'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      // Viewfinder corners removed - pure white canvas per design system
                      Positioned(
                        bottom: 44,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Align QR code within frame',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ClayButton(
              variant: ClayButtonVariant.primary,
              height: 54,
              onPressed: trip != null && trip.hasEnded
                  ? _showTripEndedMessage
                  : () => _showManualEntrySheet(context),
              child: const Text('Enter Reference Manually'),
            ),
          ],
        ),
      ),
    );
  }

  /// Chip label for the staffing trip card's upcoming schedule.
  String _upcomingChipLabel(ScannerStore store) {
    final start = store.upcomingDate;
    if (start == null) return 'Next available trip';
    if (!store.isShowingNextWeek || store.upcomingEndDate == null) {
      return 'Upcoming: ${Trip.formatDateLabel(start)}';
    }
    final end = store.upcomingEndDate!;
    final sameDay = end.year == start.year &&
        end.month == start.month &&
        end.day == start.day;
    final startLabel = Trip.formatShortDateLabel(start);
    return sameDay
        ? 'Next week: $startLabel'
        : 'Next week: $startLabel – ${Trip.formatShortDateLabel(end)}';
  }

  /// Merged card: Staffing Trip summary + upcoming notice in one compact card.
  Widget _buildUnifiedTripCard(ScannerStore store, Trip trip) {
    final statusText = trip.hasEnded
        ? 'Trip Ended'
        : trip.hasStarted
            ? 'In Progress'
            : 'Scheduled';
    final statusColor = trip.hasEnded
        ? ClayColors.bad
        : trip.hasStarted
            ? ClayColors.primary
            : ClayColors.muted;
    final isUpcoming = store.isShowingUpcoming;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClayCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Staffing Trip:',
                      style: TextStyle(
                        color: ClayColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    if (isUpcoming) ...[
                      const SizedBox(width: 8),
                      ClayContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        color: ClayColors.primary.withValues(alpha: 0.08),
                        borderRadius: 20,
                        child: Text(
                          _upcomingChipLabel(store),
                          style: const TextStyle(
                            color: ClayColors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  trip.id,
                  softWrap: true,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: ClayColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$statusText · ${trip.scheduleLine}',
                  softWrap: true,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: trip.hasEnded ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ClayColors.ok.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ClayColors.ok.withValues(alpha: 0.4)),
                  ),
                  child: const Text(
                    'Trip matching enforced',
                    style: TextStyle(
                      color: ClayColors.ok,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${trip.booked}/${trip.capacityInstance} booked',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  void _navigateToHistory(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute(
        builder: (context) => const ScanHistoryScreen(),
      ),
    );
  }
}