import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/booking.dart';
import '../models/trip.dart';
import '../services/api_client.dart';
import '../widgets/offline_notice_card.dart';

const String _prefsBookingRefKey = 'current_booking_reference';
const String _prefsStudentIdKey = 'current_student_id';
const String _prefsStudentNameKey = 'current_student_name';

/// Shift filter applied client-side to the loaded trip list.
enum TripShiftFilter { all, morning, afternoon }

/// The default schedule has no Saturday/Sunday service, so the calendar
/// picker only offers Mondays to Fridays.
bool isBookableWeekday(DateTime day) =>
    day.weekday != DateTime.saturday && day.weekday != DateTime.sunday;

/// The first bookable (Monday to Friday) day on or after [day], normalized to
/// midnight. Useful for choosing a valid calendar `initialDate` when today
/// falls on a weekend.
DateTime nextBookableWeekday(DateTime day) {
  var candidate = DateTime(day.year, day.month, day.day);
  while (!isBookableWeekday(candidate)) {
    candidate = candidate.add(const Duration(days: 1));
  }
  return candidate;
}

class BookingStore extends ChangeNotifier {
  /// Strict student ID format: exactly two digits, a dash, and five digits
  /// (e.g. 24-68943). Enforced after trimming outer whitespace.
  static final RegExp studentIdPattern = RegExp(r'^\d{2}-\d{5}$');

  final ApiClient _apiClient;
  final DateTime Function() _clock;

  BookingStore({ApiClient? apiClient, DateTime Function()? clock})
      : _apiClient = apiClient ?? ApiClient(),
        _clock = clock ?? DateTime.now;

  /// Current local time. Overridable in tests so date-dependent UI is
  /// deterministic regardless of the real calendar.
  DateTime get now => _clock();

  final List<Trip> trips = [];
  Booking? current;
  bool isLoading = false;
  String? errorMessage;
  bool offlineError = false;

  /// Logged-in student session (Name + normalized ID Number). Booking is only
  /// allowed while this session is complete.
  String? _studentName;
  String? _studentId;

  String? get studentName => _studentName;
  String? get studentId => _studentId;

  /// Returns true when [raw] is a student ID in the strict format
  /// ^\d{2}-\d{5}$ (two digits, a dash, and five digits, e.g. 24-68943)
  /// after trimming outer whitespace.
  static bool isValidStudentId(String? raw) {
    if (raw == null) return false;
    return studentIdPattern.hasMatch(raw.trim());
  }

  bool get isLoggedIn =>
      (_studentName?.isNotEmpty ?? false) && (_studentId?.isNotEmpty ?? false);

  /// Selected calendar date (date-only), or null to show all upcoming
  /// weekdays.
  DateTime? selectedDate;

  /// Client-side shift filter over the loaded trips.
  TripShiftFilter shiftFilter = TripShiftFilter.all;

  Future<void> initialize() async {
    await _restoreStudentSession();
    await _restoreBookingReference();
    await loadTrips();
  }

  /// Load the persisted student session (Name + normalized ID).
  Future<void> _restoreStudentSession() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_prefsStudentNameKey)?.trim() ?? '';
    final id = normalizeStudentId(prefs.getString(_prefsStudentIdKey) ?? '');
    if (name.isNotEmpty && id.isNotEmpty && isValidStudentId(id)) {
      _studentName = name;
      _studentId = id;
    } else {
      _studentName = null;
      _studentId = null;
    }
  }

  Future<void> _saveStudentSession(String name, String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsStudentNameKey, name);
    await prefs.setString(_prefsStudentIdKey, normalizeStudentId(id));
  }

  Future<void> _clearBookingReference() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsBookingRefKey);
  }

  Future<void> _restoreBookingReference() async {
    final prefs = await SharedPreferences.getInstance();
    final reference = prefs.getString(_prefsBookingRefKey);
    if (reference != null && reference.isNotEmpty) {
      await refreshCurrentBooking(reference);
    } else if ((_studentId ?? '').isNotEmpty) {
      await refreshCurrentBookingByStudentId(_studentId!);
    }
  }

  Future<void> _saveBookingIdentity(
    String? reference,
    String? studentId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (reference != null && reference.isNotEmpty) {
      await prefs.setString(_prefsBookingRefKey, reference);
    } else {
      await prefs.remove(_prefsBookingRefKey);
    }
    if (studentId != null && studentId.isNotEmpty) {
      await prefs.setString(_prefsStudentIdKey, normalizeStudentId(studentId));
    } else {
      await prefs.remove(_prefsStudentIdKey);
    }
  }

  /// Log in with a student Name and ID Number. Both are required; the ID is
  /// normalized before it is persisted and used for booking lookups.
  ///
  /// Returns null on success, or a user-facing error message.
  Future<String?> signIn(String name, String idNumber) async {
    final trimmedName = name.trim();
    final normalizedId = normalizeStudentId(idNumber);
    if (trimmedName.isEmpty) {
      return 'Please enter your Name.';
    }
    if (normalizedId.isEmpty) {
      return 'Please enter your ID Number.';
    }
    if (!isValidStudentId(normalizedId)) {
      return 'Invalid ID number';
    }

    await _clearBookingReference();
    _studentName = trimmedName;
    _studentId = normalizedId;
    await _saveStudentSession(trimmedName, normalizedId);
    current = null;
    clearError(notify: false);
    notifyListeners();
    return null;
  }

  /// Clear the locally persisted student session and any local booking state.
  /// The server-side booking (if any) is left untouched.
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsStudentNameKey);
    await prefs.remove(_prefsStudentIdKey);
    await prefs.remove(_prefsBookingRefKey);
    _studentName = null;
    _studentId = null;
    current = null;
    clearError(notify: false);
    notifyListeners();
  }

  /// Refresh the active booking for the currently logged-in student. Falls
  /// back to the stored booking reference when one is present.
  Future<void> refreshActiveBooking() async {
    final booking = current;
    if (booking != null &&
        booking.status == BookingStatus.confirmed &&
        booking.reference.isNotEmpty) {
      await refreshCurrentBooking(booking.reference);
      return;
    }
    final id = _studentId;
    if (id != null && id.isNotEmpty) {
      await refreshCurrentBookingByStudentId(id);
    }
  }

  /// Normalize a student ID the same way the backend does: trim outer
  /// whitespace, collapse internal whitespace, and uppercase.
  static String normalizeStudentId(String raw) => raw
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .join(' ')
      .toUpperCase();

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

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

  Future<void> loadTrips({DateTime? forDate}) async {
    if (forDate != null) {
      selectedDate = DateTime(forDate.year, forDate.month, forDate.day);
    }
    _setLoading(true);
    clearError(notify: false);
    try {
      final fetchedTrips = await _apiClient.getTrips(
        date: selectedDate == null ? null : _ymd(selectedDate!),
      );
      trips
        ..clear()
        ..addAll(fetchedTrips);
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

  /// Picks a calendar date (null = all upcoming weekdays) and reloads trips.
  /// The selected date is kept across offline retries.
  Future<void> selectDate(DateTime? date) async {
    selectedDate = date == null
        ? null
        : DateTime(date.year, date.month, date.day);
    await loadTrips();
  }

  /// Sets the browsing date without reloading trips. Intended for
  /// initializing a screen before its first frame so the UI never flashes a
  /// previously selected date. Follow with [loadTrips].
  void primeSelectedDate(DateTime date) {
    selectedDate = DateTime(date.year, date.month, date.day);
  }

  /// Trips visible under the current shift filter (date filtering is done by
  /// the API).
  List<Trip> get visibleTrips {
    switch (shiftFilter) {
      case TripShiftFilter.all:
        return trips;
      case TripShiftFilter.morning:
        return trips.where((t) => t.shift == 'morning').toList(growable: false);
      case TripShiftFilter.afternoon:
        return trips
            .where((t) => t.shift == 'afternoon')
            .toList(growable: false);
    }
  }

  void setShiftFilter(TripShiftFilter filter) {
    if (shiftFilter == filter) return;
    shiftFilter = filter;
    notifyListeners();
  }

  Future<String?> book(Trip trip, String name, String studentId) async {
    if (!isLoggedIn) {
      return 'Please log in first to book a trip.';
    }
    final trimmedName = name.trim();
    final normalizedId = normalizeStudentId(studentId);
    if (trimmedName.isEmpty || normalizedId.isEmpty) {
      return 'Please enter your Name and ID Number.';
    }
    if (!isValidStudentId(normalizedId)) {
      return 'Invalid ID number';
    }
    _setLoading(true);
    clearError(notify: false);
    try {
      final response = await _apiClient.createBooking(
        tripId: trip.id,
        studentName: trimmedName,
        studentId: normalizedId,
      );
      current = Booking.fromBookingOut(response.booking, response.trip);
      _studentName = trimmedName;
      _studentId = normalizedId;
      await _saveBookingIdentity(current!.reference, current!.studentId);
      await _saveStudentSession(trimmedName, current!.studentId);
      await loadTrips();
      return null;
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        return _handleError(e, 'Booking failed');
      }
      final msg = e.detail ?? e.message;
      _setError(msg);
      return msg;
    } catch (e) {
      return _handleError(e, 'Booking failed');
    } finally {
      _setLoading(false);
    }
  }

  /// Books a trip using the currently logged-in student (persisted Name + ID).
  /// Returns null on success or an error message.
  Future<String?> bookForCurrentStudent(Trip trip) async {
    final name = _studentName;
    final id = _studentId;
    if (name == null || name.isEmpty || id == null || id.isEmpty) {
      return 'Please log in first to book a trip.';
    }
    return book(trip, name, id);
  }

  Future<void> refreshCurrentBooking([String? reference]) async {
    final ref = reference ?? current?.reference;
    if (ref == null) return;

    _setLoading(true);
    clearError(notify: false);
    try {
      final response = await _apiClient.getBooking(ref);
      current = Booking.fromBookingOut(response.booking, response.trip);
      await _saveBookingIdentity(current!.reference, current!.studentId);
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        _handleError(e, 'Failed to refresh booking');
      } else if (e.statusCode == 404) {
        current = null;
        await _clearBookingReference();
      } else {
        _setError(e.detail ?? e.message);
      }
    } catch (e) {
      _handleError(e, 'Failed to refresh booking');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshCurrentBookingByStudentId(String studentId) async {
    final normalized = normalizeStudentId(studentId);
    if (normalized.isEmpty) return;

    _setLoading(true);
    clearError(notify: false);
    try {
      final matches = await _apiClient.lookupBookings(studentId: normalized);
      final now = DateTime.now();
      // Active = confirmed booking on the soonest upcoming trip.
      Booking? best;
      for (final item in matches) {
        final booking = Booking.fromBookingOut(item.booking, item.trip);
        if (booking.status != BookingStatus.confirmed) continue;
        if (booking.trip.departure.isBefore(now)) continue;
        if (best == null ||
            booking.trip.departure.isBefore(best.trip.departure)) {
          best = booking;
        }
      }
      current = best;
      // Keep the student ID (part of the session) and only update/clear the
      // booking reference.
      await _saveBookingIdentity(best?.reference, normalized);
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        _handleError(e, 'Failed to look up booking');
      } else {
        _setError(e.detail ?? e.message);
      }
    } catch (e) {
      _handleError(e, 'Failed to look up booking');
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> cancel() async {
    final booking = current;
    if (booking == null || booking.status != BookingStatus.confirmed) {
      return 'Nothing to cancel.';
    }
    if (booking.trip.hasEnded) {
      return 'Cancellation is no longer available; trip has ended.';
    }
    if (booking.trip.hasStarted) {
      return 'Cancellation is no longer available; trip has started.';
    }

    _setLoading(true);
    clearError(notify: false);
    try {
      final response = await _apiClient.cancelBooking(booking.reference);
      current = Booking.fromBookingOut(response.booking, response.trip);
      await loadTrips();
      if (current?.status == BookingStatus.cancelled) {
        await _clearBookingReference();
      }
      return null;
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        return _handleError(e, 'Cancellation failed');
      }
      final msg = e.detail ?? e.message;
      _setError(msg);
      return msg;
    } catch (e) {
      return _handleError(e, 'Cancellation failed');
    } finally {
      _setLoading(false);
    }
  }

  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }
}
