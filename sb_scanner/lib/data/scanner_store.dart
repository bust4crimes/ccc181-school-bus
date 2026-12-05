import 'package:flutter/foundation.dart';
import '../models/booking.dart';
import '../models/scan_result.dart';
import '../models/trip.dart';
import '../services/api_client.dart';
import '../widgets/offline_notice_card.dart';

/// Passwordless staff scanner state. No PIN/login: the app opens straight
/// into the QR scanner. [staffTrip] scopes scan + confirm-boarding to the
/// bus trip the staff member is currently staffing.
class ScannerStore extends ChangeNotifier {
  final ApiClient _apiClient;
  final DateTime Function() _now;

  ScannerStore({ApiClient? apiClient, DateTime Function()? now})
    : _apiClient = apiClient ?? ApiClient(),
      _now = now ?? DateTime.now;

  final List<Trip> trips = [];
  Trip? staffTrip;
  bool isLoading = false;
  String? errorMessage;
  bool offlineError = false;

  /// Whether the current local day is a Saturday or Sunday. The campus bus
  /// does not run on weekends, so no trips can be scheduled for those days.
  bool get isWeekendToday {
    final now = _now();
    return now.weekday >= DateTime.saturday;
  }

  Future<void> loadTrips() async {
    final today = _now();
    _setLoading(true);
    clearError(notify: false);
    if (today.weekday >= DateTime.saturday) {
      // No bus service on weekends: nothing can be selected today.
      trips.clear();
      _setLoading(false);
      return;
    }
    try {
      final fetched = await _apiClient.getTrips(date: _formatDate(today));
      trips
        ..clear()
        ..addAll(fetched.where((t) => _isSameLocalDay(t.departure, today)));
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        _handleError(e, 'Failed to load trips');
      } else {
        _setError(e.detail ?? e.message);
      }
    } catch (e) {
      _handleError(e, 'Failed to load trips');
    } finally {
      _setLoading(false);
    }
  }

  void setStaffTrip(Trip? trip) {
    staffTrip = trip;
    notifyListeners();
  }

  Future<ScanOut> scanReference(String reference) async {
    final trip = staffTrip;
    if (trip != null && trip.hasEnded) {
      return ScanOut(
        result: ScanResult.expired,
        message: 'This trip has already ended. Scanning is no longer available.',
      );
    }
    _setLoading(true);
    clearError(notify: false);
    try {
      return await _apiClient.scanReference(
        reference: reference.trim(),
        staffTripId: staffTrip?.id,
      );
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        final msg = _handleError(e, 'Scan failed');
        return ScanOut(result: ScanResult.notFound, message: msg);
      }
      _setError(e.detail ?? e.message);
      return ScanOut(
        result: ScanResult.notFound,
        message: e.detail ?? e.message,
      );
    } catch (e) {
      final msg = _handleError(e, 'Scan failed');
      return ScanOut(result: ScanResult.notFound, message: msg);
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> confirmBoarding(Booking booking) async {
    if (staffTrip?.hasEnded == true) {
      return 'This trip has already ended; boarding is no longer available.';
    }
    _setLoading(true);
    clearError(notify: false);
    try {
      await _apiClient.confirmBoarding(
        reference: booking.reference,
        staffTripId: staffTrip?.id,
      );
      return null;
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        return _handleError(e, 'Boarding confirmation failed');
      }
      final msg = e.detail ?? e.message;
      _setError(msg);
      return msg;
    } catch (e) {
      return _handleError(e, 'Boarding confirmation failed');
    } finally {
      _setLoading(false);
    }
  }

  /// Local calendar day as `YYYY-MM-DD` (e.g. '2026-12-04').
  static String _formatDate(DateTime d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${twoDigits(d.month)}-${twoDigits(d.day)}';
  }

  /// True when [departure] falls on the same local calendar day as [day].
  static bool _isSameLocalDay(DateTime departure, DateTime day) {
    final d = departure.toLocal();
    return d.year == day.year && d.month == day.month && d.day == day.day;
  }

  void _setLoading(bool loading) {
    isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error, {bool isOffline = false}) {
    errorMessage = error;
    offlineError = isOffline;
    notifyListeners();
  }

  void clearError({bool notify = true}) {
    if (errorMessage == null && !offlineError) return;
    errorMessage = null;
    offlineError = false;
    if (notify) notifyListeners();
  }

  String _handleError(Object e, String fallbackMessage) {
    if (isOfflineError(e)) {
      debugPrint('Offline error caught: $e');
      const msg =
          "You're offline. Can't reach the campus bus server right now.";
      _setError(msg, isOffline: true);
      return msg;
    }
    final msg = '$fallbackMessage: $e';
    _setError(msg);
    return msg;
  }

  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }
}
