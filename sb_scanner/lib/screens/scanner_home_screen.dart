import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../data/scanner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/offline_notice_card.dart';
import 'scan_result_screen.dart';
import 'select_trip_screen.dart';

/// Passwordless scanner home. Opens straight into the QR scanner — no login,
/// no PIN. The staff member picks the trip they are staffing (via the trip
/// chip / change button), then scans student e-tickets.
class ScannerHomeScreen extends StatefulWidget {
  const ScannerHomeScreen({super.key});

  @override
  State<ScannerHomeScreen> createState() => _ScannerHomeScreenState();
}

class _ScannerHomeScreenState extends State<ScannerHomeScreen> {
  late final MobileScannerController _scannerController;
  bool _isProcessingScan = false;
  bool _isLeaving = false;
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
    if (_isProcessingScan) return;
    final barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        _isProcessingScan = true;
        try {
          await _stopCamera();
          if (!mounted) return;
          await _runScan(rawValue);
        } finally {
          _isProcessingScan = false;
        }
        break;
      }
    }
  }

  Future<void> _runScan(String reference) async {
    final store = Provider.of<ScannerStore>(context, listen: false);
    if (store.staffTrip == null) {
      _promptPickTrip();
      return;
    }
    if (store.staffTrip!.hasEnded) {
      _showTripEndedMessage();
      return;
    }
    try {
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
    } finally {
      if (mounted && !_isLeaving) {
        try {
          await _scannerController.start();
        } catch (_) {}
      }
    }
  }

  void _promptPickTrip() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Select the bus trip you are staffing first.')),
    );
    _leaveScanner();
  }

  void _showTripEndedMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'This trip has already ended. Scanning and boarding are no longer available.',
        ),
        backgroundColor: AppColors.bad,
      ),
    );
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
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.text,
                ),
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
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.text),
            ),
            const SizedBox(height: 8),
            const Text(
              'Type the booking reference shown on the student\'s e-ticket.',
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _manualRefController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Booking Reference (e.g. SB-261231 0090)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit_outlined),
              ),
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (value) {
                final ref = value.trim();
                if (ref.isEmpty) return;
                Navigator.pop(ctx);
                _runScan(ref);
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final ref = _manualRefController.text.trim();
                  if (ref.isEmpty) return;
                  Navigator.pop(ctx);
                  _runScan(ref);
                },
                child: const Text('Verify Reference'),
              ),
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
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _scannerController,
            builder: (context, state, child) {
              final isOn = state.torchState == TorchState.on;
              return IconButton(
                icon: Icon(isOn ? Icons.flash_on : Icons.flash_off,
                    color: AppColors.primary),
                onPressed: () => _scannerController.toggleTorch(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz, color: AppColors.primary),
            onPressed: () {
              _leaveScanner();
            },
            tooltip: 'Change Trip',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (trip != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Staffing Trip:',
                              style: TextStyle(color: AppColors.muted, fontSize: 12)),
                          Text(trip.id,
                              softWrap: true,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.primary)),
                          const SizedBox(height: 4),
                          Text(
                            '${trip.hasEnded ? 'Trip Ended' : trip.hasStarted ? 'In Progress' : 'Scheduled'} · ${trip.scheduleLine}',
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: trip.hasEnded
                                  ? AppColors.bad
                                  : AppColors.muted,
                              fontSize: 12,
                              fontWeight: trip.hasEnded
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${trip.booked}/${trip.capacityInstance} booked',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.badTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.bad),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.bad),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No trip selected. Choose the bus trip you are staffing to start scanning.',
                        style: TextStyle(color: AppColors.bad, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            if (trip != null && trip.hasEnded)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.badTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.bad),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.timer_off_outlined, color: AppColors.bad),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Trip Ended — this trip has already ended. Scanning and boarding are blocked.',
                          style: TextStyle(
                            color: AppColors.bad,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary, width: 3),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: _handleBarcode,
                        errorBuilder: (context, error, child) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.camera_alt_outlined,
                                      size: 64, color: Colors.white54),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Camera unavailable\n(${error.errorCode.name})',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 14),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: () => _scannerController.start(),
                                    child: const Text('Retry Camera'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      Positioned(
                        bottom: 20,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Align QR code within frame',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.keyboard_outlined),
                label: const Text('Enter Reference Manually'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: trip != null && trip.hasEnded
                    ? _showTripEndedMessage
                    : () => _showManualEntrySheet(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
