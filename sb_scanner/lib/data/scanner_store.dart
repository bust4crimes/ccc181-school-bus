import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/booking.dart';
import '../models/scan_history.dart';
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
  final SharedPreferences? prefs;

  ScannerStore({
    ApiClient? apiClient,
    DateTime Function()? now,
    this.prefs,
  }) : _apiClient = apiClient ?? ApiClient(),
      _now = now ?? DateTime.now;

  /// Trips on today's calendar day.
  final List<Trip> todayTrips = [];

  /// The upcoming schedule's trips, shown when today has no service (weekends
  /// or a weekday with no trips).
  final List<Trip> upcomingTrips = [];

  /// The selectable trips currently shown by the trip-selection screen.
  /// Holds today's schedule when available, otherwise the upcoming schedule's.
  final List<Trip> trips = [];

  /// Calendar date of the first [upcomingTrips] trip.
  DateTime? upcomingDate;

  /// Calendar date of the last [upcomingTrips] trip (a later day when the
  /// weekend next-week schedule spans Monday through Friday).
  DateTime? upcomingEndDate;

  /// Whether [trips] contains an upcoming schedule instead of today's.
  bool isShowingUpcoming = false;

  /// Whether [trips] contains next week's Monday-Friday schedule because
  /// today is a weekend.
  bool isShowingNextWeek = false;

  Trip? staffTrip;
  bool isLoading = false;
  String? errorMessage;
  bool offlineError = false;

  /// True once [loadTrips] has run at least once. The startup splash performs
  /// the initial load, so the trip-selection screen must not fetch again when
  /// it first mounts.
  bool hasLoadedOnce = false;

  /// Whether today has any scheduled trips.
  bool get hasTripsToday => todayTrips.isNotEmpty;

  /// Whether a trip is available to select (today or an upcoming schedule).
  bool get hasSelectableTrips => trips.isNotEmpty;

  /// Whether the current local day is a weekend (Saturday or Sunday). Weekends
  /// have no service today, so the upcoming week's weekday schedule is shown.
  bool get isWeekendToday {
    final now = _now();
    return now.weekday == DateTime.saturday ||
        now.weekday == DateTime.sunday;
  }

  /// Confirmed boardings only, persisted across app restarts.
  List<ScanHistoryItem> scanHistory = [];

  /// Key used in SharedPreferences for the history list.
  static const String _historyKey = 'scan_history';

  /// Entries that represent completed, confirmed boardings.
  ///
  /// Older persisted entries may include scanned-only, wrong-trip, or used
  /// tickets; those are filtered out everywhere history is displayed.
  List<ScanHistoryItem> get boardingHistory => scanHistory
      .where((item) => item.isConfirmedBoarding)
      .toList(growable: false);



  /// Saves the current history list to SharedPreferences.
  Future<void> _saveHistory() async {
    if (prefs == null) return;
    final jsonList = scanHistory.map((item) => jsonEncode(item.toJson())).toList(growable: false);
    prefs!.setStringList(_historyKey, jsonList);
  }

  /// Clears the scan history and persists an empty list to SharedPreferences.
  Future<void> clearHistory() async {
    scanHistory = [];
    await _saveHistory();
  }

  /// Loads today's trips. On weekdays the next calendar day is used as a
  /// fallback when today has no schedule. On weekends the loader jumps to next
  /// week's Monday-Friday schedule so staff can still select a trip and have
  /// ticket/trip matching enforced.
  Future<void> loadTrips() async {
    final today = _now();
    todayTrips.clear();
    upcomingTrips.clear();
    trips.clear();
    upcomingDate = null;
    upcomingEndDate = null;
    isShowingUpcoming = false;
    isShowingNextWeek = false;
    _setLoading(true);
    clearError(notify: false);

    try {
      if (today.weekday == DateTime.saturday ||
          today.weekday == DateTime.sunday) {
        // No service today: jump to next week's Monday-Friday schedule.
        final weekdays = _nextWeekWeekdays(today);
        final fetchedByDay = await Future.wait(
          weekdays.map((day) => _apiClient.getTrips(date: _formatDate(day))),
        );
        for (var i = 0; i < weekdays.length; i++) {
          upcomingTrips.addAll(
            fetchedByDay[i].where(
              (t) => _isSameLocalDay(t.departure, weekdays[i]),
            ),
          );
        }
        if (upcomingTrips.isNotEmpty) {
          upcomingDate = upcomingTrips.first.departure;
          upcomingEndDate = upcomingTrips.last.departure;
          isShowingUpcoming = true;
          isShowingNextWeek = true;
          trips.addAll(upcomingTrips);
        }
      } else {
        final fetched = await _apiClient.getTrips(date: _formatDate(today));
        todayTrips.addAll(
          fetched.where((t) => _isSameLocalDay(t.departure, today)),
        );

        if (todayTrips.isNotEmpty) {
          trips.addAll(todayTrips);
        } else {
          // Show the next calendar day's trips as selectable "upcoming" trips.
          final nextDay = _nextDay(today);
          final fetched = await _apiClient.getTrips(date: _formatDate(nextDay));
          upcomingTrips.addAll(
            fetched.where((t) => _isSameLocalDay(t.departure, nextDay)),
          );
          if (upcomingTrips.isNotEmpty) {
            upcomingDate = nextDay;
            upcomingEndDate = nextDay;
            isShowingUpcoming = true;
            trips.addAll(upcomingTrips);
          }
        }
      }
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        _handleError(e, 'Failed to load trips');
      } else {
        _setError(e.detail ?? e.message);
      }
    } catch (e) {
      _handleError(e, 'Failed to load trips');
    } finally {
      hasLoadedOnce = true;
      _setLoading(false);
    }
  }

  void setStaffTrip(Trip? trip) {
    staffTrip = trip;
    notifyListeners();
  }

  /// Scans an e-ticket reference.
  ///
  /// When trips are available a staff trip must be selected so the backend can
  /// match the ticket's trip. Only days with no selectable trips fall back to
  /// general verification (no `staff_trip_id` sent).
  Future<ScanOut> scanReference(String reference) async {
    final trip = staffTrip;
    if (trip != null && trip.hasEnded) {
      return ScanOut(
        result: ScanResult.expired,
        message:
            'This trip has already ended. Scanning is no longer available.',
      );
    }
    // Enforce the older behavior: once trips are available, a staff trip must
    // be selected so ticket/trip matching can run. Only days with no trips at
    // all fall back to general verification.
    if (trip == null && trips.isNotEmpty) {
      return ScanOut(
        result: ScanResult.notFound,
        message: 'Select the bus trip you are staffing before scanning.',
      );
    }
    _setLoading(true);
    clearError(notify: false);
    try {
      final result = await _apiClient.scanReference(
        reference: reference.trim(),
        staffTripId: staffTrip?.id,
      );
      return result;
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
    if (staffTrip == null && trips.isNotEmpty) {
      return 'Select the bus trip you are staffing before confirming boarding.';
    }
    // Defensive client-side check: the backend enforces this too, but this
    // keeps the UI from ever confirming a ticket for a different trip.
    final selected = staffTrip;
    if (selected != null && booking.trip.id != selected.id) {
      return 'This ticket belongs to a different bus trip (${booking.trip.id}).';
    }
    _setLoading(true);
    clearError(notify: false);
    try {
      await _apiClient.confirmBoarding(
        reference: booking.reference,
        staffTripId: staffTrip?.id,
      );
      // Persist the boarded ticket to history
      final now = DateTime.now();
      final status = 'Boarded';
      final existingIndex = scanHistory.indexWhere(
        (item) => item.reference == booking.reference,
      );
      final trip = booking.trip;
      final newItem = ScanHistoryItem.fromScan(
        reference: booking.reference,
        passengerName: booking.studentName,
        studentId: booking.studentId,
        trip: trip,
        timestamp: now,
        status: status,
      );
      if (existingIndex >= 0) {
        // Update existing item's timestamp and status
        scanHistory[existingIndex] = newItem.copyWith(
          timestamp: now,
          status: status,
        );
      } else {
        // Add new item at the top
        scanHistory.insert(0, newItem);
      }
      await _saveHistory();
      notifyListeners();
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

  /// The next calendar day after [day] (today is never returned).
  static DateTime _nextDay(DateTime day) {
    return DateTime(day.year, day.month, day.day)
        .add(const Duration(days: 1));
  }

  /// Monday through Friday of the week after [day].
  ///
  /// Used on weekends so the scanner can show next week's weekday schedule.
  static List<DateTime> _nextWeekWeekdays(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    final daysUntilMonday = (DateTime.monday - date.weekday + 7) % 7;
    final monday = date.add(
      Duration(days: daysUntilMonday == 0 ? 7 : daysUntilMonday),
    );
    return List<DateTime>.generate(
      5,
      (index) => monday.add(Duration(days: index)),
      growable: false,
    );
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