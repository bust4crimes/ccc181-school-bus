import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/booking.dart';
import '../models/trip.dart';
import '../services/api_client.dart';
import '../widgets/offline_notice_card.dart';

const String _prefsBookingRefKey = 'current_booking_reference';
const String _prefsStudentIdKey = 'current_student_id';
const String _prefsStudentNameKey = 'current_student_name';
const String _prefsStudentFirstNameKey = 'current_student_first_name';
const String _prefsStudentLastNameKey = 'current_student_last_name';
const String _prefsDismissedHistoryKey = 'dismissed_booking_history';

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
  /// Shown before a booking exists. A booking reference is only assigned by
  /// the backend when the booking is actually created.
  static const String pendingReferenceLabel = 'Assigned upon confirmation';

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

  /// The booking returned by the most recent successful create-booking call.
  /// The confirmation screen uses this snapshot so a background refresh can
  /// never replace it with an older booking.
  Booking? lastCreatedBooking;

  /// All bookings for the current student, ordered newest first (matches backend).
  final List<Booking> allBookings = [];

  /// Invalidates in-flight booking lookups whenever a local create/cancel has
  /// already updated [allBookings], so a stale response cannot replace it.
  int _bookingsGeneration = 0;

  /// Booking references the student has hidden from Booking History.
  final Set<String> _dismissedHistoryRefs = <String>{};

  /// True once the persisted history dismissals have been read.
  bool _historyRestored = false;

  /// Shared in-flight history restore so concurrent screens never race.
  Future<void>? _historyRestoreFuture;

  bool isLoading = false;
  String? errorMessage;
  bool offlineError = false;

  /// Confirmed bookings whose trip has not ended. Only bookings with status
  /// [BookingStatus.confirmed] appear as active; cancelled, used, boarded,
  /// scanned, completed, or ended bookings are excluded.
  List<Booking> get activeBookings => allBookings
      .where((b) => b.status == BookingStatus.confirmed && !b.trip.hasEnded)
      .toList(growable: false);

  /// Every booking that is no longer active: cancelled, used, boarded, scanned,
  /// completed, and ended trips - even when the trip's scheduled end time has
  /// not been reached yet (e.g. a booking cancelled before departure). This is
  /// the exact complement of [activeBookings], so a booking can never vanish
  /// from both lists. Dismissed trips are excluded; newest first (the backend
  /// returns records newest first and this preserves that order).
  List<Booking> get historyBookings => allBookings
      .where((b) => !(b.status == BookingStatus.confirmed && !b.trip.hasEnded))
      .where((b) => !_dismissedHistoryRefs.contains(b.reference))
      .toList(growable: false);

  /// True once the persisted student session has been read.
  bool sessionRestored = false;

  /// The pending background booking lookup for the active student.
  Future<void>? _bookingRestoreFuture;

  /// Shared in-flight startup restore so concurrent callers (app bootstrap and
  /// an action gate) never read SharedPreferences twice or race each other.
  Future<void>? _sessionRestoreFuture;

  bool _disposed = false;

  @override
  void notifyListeners() {
    // An in-flight lookup may complete after the store is disposed (e.g. a
    // widget test tearing down). Never touch ChangeNotifier state after that.
    if (_disposed) return;
    super.notifyListeners();
  }

  /// Logged-in student session (First Name + Last Name + normalized ID
  /// Number). Booking is only allowed while this session is complete. The
  /// combined [studentName] is kept for legacy widgets/fields that still
  /// expect a single display name.
  String? _studentFirstName;
  String? _studentLastName;
  String? _studentId;

  String? get studentFirstName => _studentFirstName;
  String? get studentLastName => _studentLastName;
  String? get studentId => _studentId;

  String? get studentName {
    final first = _studentFirstName;
    final last = _studentLastName;
    if ((first == null || first.isEmpty) && (last == null || last.isEmpty)) {
      return null;
    }
    return [first ?? '', last ?? ''].where((p) => p.isNotEmpty).join(' ');
  }

  /// Returns true when [raw] is a student ID in the strict format
  /// ^\d{2}-\d{5}$ (two digits, a dash, and five digits, e.g. 24-68943)
  /// after trimming outer whitespace.
  static bool isValidStudentId(String? raw) {
    if (raw == null) return false;
    return studentIdPattern.hasMatch(raw.trim());
  }

  bool get isLoggedIn {
    final hasName =
        (_studentFirstName?.isNotEmpty ?? false) ||
        (_studentLastName?.isNotEmpty ?? false);
    return hasName && (_studentId?.isNotEmpty ?? false);
  }

  /// Selected calendar date (date-only), or null to show all upcoming
  /// weekdays.
  DateTime? selectedDate;

  /// Client-side shift filter over the loaded trips.
  TripShiftFilter shiftFilter = TripShiftFilter.all;

  /// Restores the persisted student session. This is intentionally fast: it
  /// only reads SharedPreferences so the main page can appear immediately
  /// while the saved session is applied in the background. The active booking
  /// is refreshed afterwards.
  Future<void> restoreSession() {
    if (sessionRestored) return Future<void>.value();
    return _sessionRestoreFuture ??= _restoreSessionOnce();
  }

  Future<void> _restoreSessionOnce() async {
    try {
      await _restoreStudentSession();
    } finally {
      sessionRestored = true;
      notifyListeners();
      _bookingRestoreFuture = _restoreBookingReference();
      unawaited(_bookingRestoreFuture!);
    }
  }

  /// Full startup (session + active booking + trips). Kept for callers and
  /// tests that need everything loaded before proceeding.
  Future<void> initialize() async {
    await restoreSession();
    final pending = _bookingRestoreFuture;
    if (pending != null) {
      await pending;
    }
    await loadTrips();
  }

  /// Load the persisted student session (First Name + Last Name + ID).
  Future<void> _restoreStudentSession() async {
    final prefs = await SharedPreferences.getInstance();
    // A student may have logged in while the read was in flight; never
    // overwrite that fresher session with stale persisted values.
    if (isLoggedIn) return;

    final id = normalizeStudentId(prefs.getString(_prefsStudentIdKey) ?? '');
    var first = _normalizeName(
      prefs.getString(_prefsStudentFirstNameKey) ?? '',
    );
    var last = _normalizeName(prefs.getString(_prefsStudentLastNameKey) ?? '');

    // Migrate sessions saved before first/last names existed: the old key
    // held one combined display name.
    if (first.isEmpty && last.isEmpty) {
      final parts = splitStudentName(
        prefs.getString(_prefsStudentNameKey) ?? '',
      );
      first = parts[0];
      last = parts[1];
    }

    if ((first.isNotEmpty || last.isNotEmpty) &&
        id.isNotEmpty &&
        isValidStudentId(id)) {
      _studentFirstName = first;
      _studentLastName = last;
      _studentId = id;
    } else {
      _studentFirstName = null;
      _studentLastName = null;
      _studentId = null;
    }
  }

  Future<void> _saveStudentSession(
    String firstName,
    String lastName,
    String id,
  ) async {
    final first = _normalizeName(firstName);
    final last = _normalizeName(lastName);
    final full = [first, last].where((p) => p.isNotEmpty).join(' ');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsStudentFirstNameKey, first);
    await prefs.setString(_prefsStudentLastNameKey, last);
    await prefs.setString(_prefsStudentNameKey, full);
    await prefs.setString(_prefsStudentIdKey, normalizeStudentId(id));
  }

  /// Collapse repeated whitespace and trim a person's name.
  static String _normalizeName(String raw) =>
      raw.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).join(' ');

  /// Split a combined display name into [first, last]. Everything after the
  /// first token becomes the last name (e.g. "Budi B. Santoso" ->
  /// ["Budi", "B. Santoso"]).
  static List<String> splitStudentName(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return const ['', ''];
    if (parts.length == 1) return [parts.first, ''];
    return [parts.first, parts.sublist(1).join(' ')];
  }

  Future<void> _clearBookingReference() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsBookingRefKey);
  }

  Future<void> _restoreBookingReference() async {
    final prefs = await SharedPreferences.getInstance();
    final reference = prefs.getString(_prefsBookingRefKey);
    final studentId = _studentId;

    // Without a valid session there is no booking that can safely be shown.
    if (studentId == null || studentId.isEmpty) {
      current = null;
      if (reference != null && reference.isNotEmpty) {
        await prefs.remove(_prefsBookingRefKey);
      }
      return;
    }

    if (reference != null && reference.isNotEmpty) {
      await refreshCurrentBooking(reference);
    }

    final booking = current;
    final ownsBooking =
        booking != null && normalizeStudentId(booking.studentId) == studentId;
    if (ownsBooking) return;

    // The persisted reference was missing, stale, or belonged to another
    // student. Never surface it; look the current student up instead.
    current = null;
    if (reference != null && reference.isNotEmpty) {
      await prefs.remove(_prefsBookingRefKey);
    }
    await refreshCurrentBookingByStudentId(studentId);
  }

  Future<void> _saveBookingIdentity(
    String? reference,
    String? studentId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionId = _studentId;
    final normalized = normalizeStudentId(studentId ?? '');

    // Only persist a booking reference that belongs to the active session.
    // This prevents a previous student's booking from leaking across accounts.
    final ownsBooking =
        sessionId != null &&
        sessionId.isNotEmpty &&
        normalized.isNotEmpty &&
        normalized == sessionId;
    if (reference != null && reference.isNotEmpty && ownsBooking) {
      await prefs.setString(_prefsBookingRefKey, reference);
    } else {
      await prefs.remove(_prefsBookingRefKey);
    }

    // A booking response must never overwrite the active student's identity.
    if (sessionId != null && sessionId.isNotEmpty) {
      await prefs.setString(_prefsStudentIdKey, sessionId);
    }
  }

  /// Drops every piece of state that belongs to the previously logged-in
  /// student. Trips themselves are shared schedule data, but a cached booking
  /// (and therefore the e-ticket) belongs to exactly one student.
  void _resetStudentScopedState() {
    current = null;
    lastCreatedBooking = null;
    errorMessage = null;
    offlineError = false;
  }

  /// Log in with a student First Name, Last Name, and ID Number.
  ///
  /// The backend `POST /students/login` is the source of truth: it creates a
  /// new student on first use and rejects a mismatched name for an existing
  /// Student ID. The local session is only adopted after the backend succeeds,
  /// so a failed login never silently signs the student in locally.
  ///
  /// The optional two-argument form is kept for older callers/tests that still
  /// pass a combined display name plus ID; the name is split internally.
  ///
  /// Switching accounts clears the previous student's cached booking before
  /// the new session is persisted, then reloads the new student's active
  /// booking from the backend.
  ///
  /// Returns null on success, or a user-facing error message.
  Future<String?> signIn(
    String firstName,
    String lastName, [
    String? idNumber,
  ]) async {
    late String rawFirst;
    late String rawLast;
    late String rawId;

    if (idNumber == null) {
      // Backward-compatible combined-name form: signIn('Budi B. Santoso', id).
      final parts = splitStudentName(firstName);
      rawFirst = parts[0];
      rawLast = parts[1];
      rawId = lastName;
    } else {
      rawFirst = firstName;
      rawLast = lastName;
      rawId = idNumber;
    }

    final first = _normalizeName(rawFirst);
    final last = _normalizeName(rawLast);
    final normalizedId = normalizeStudentId(rawId);
    if (first.isEmpty) {
      return 'Please enter your First Name.';
    }
    if (last.isEmpty) {
      return 'Please enter your Last Name.';
    }
    if (normalizedId.isEmpty) {
      return 'Please enter your ID Number.';
    }
    if (!isValidStudentId(normalizedId)) {
      return 'Invalid ID number';
    }

    try {
      final student = await _apiClient.loginStudent(
        studentId: normalizedId,
        firstName: first,
        lastName: last,
      );

      // Adopt the identity returned by the backend so both names stay in sync
      // with the students table.
      final serverFirst = _normalizeName(student.firstName);
      final serverLast = _normalizeName(student.lastName);
      _studentFirstName = serverFirst.isEmpty ? first : serverFirst;
      _studentLastName = serverLast.isEmpty ? last : serverLast;
      final serverId = normalizeStudentId(student.studentId);
      _studentId = serverId.isEmpty ? normalizedId : serverId;

      _resetStudentScopedState();
      await _clearBookingReference();
      await _saveStudentSession(
        _studentFirstName!,
        _studentLastName!,
        _studentId!,
      );
      notifyListeners();

      // Reload this student's booking/e-ticket history without blocking login.
      _bookingRestoreFuture = refreshCurrentBookingByStudentId(_studentId!);
      unawaited(_bookingRestoreFuture!);
      return null;
    } on ApiException catch (e) {
      if (isOfflineError(e)) {
        return _handleError(e, 'Login failed');
      }
      // Show the backend's clear message (e.g. Student ID already registered
      // under a different name) instead of logging in locally.
      final msg = e.detail ?? e.message;
      _setError(msg);
      return msg;
    } catch (e) {
      return _handleError(e, 'Login failed');
    }
  }

  /// Clear the locally persisted student session and any local booking state.
  /// The server-side booking (if any) is left untouched.
  Future<void> signOut() async {
    // Clear the live session first so responses for the old student can no
    // longer repopulate the store while prefs are being removed.
    _studentFirstName = null;
    _studentLastName = null;
    _studentId = null;
    _resetStudentScopedState();
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsStudentFirstNameKey);
    await prefs.remove(_prefsStudentLastNameKey);
    await prefs.remove(_prefsStudentNameKey);
    await prefs.remove(_prefsStudentIdKey);
    await prefs.remove(_prefsBookingRefKey);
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
      final created = Booking.fromBookingOut(response.booking, response.trip);
      // The create response is the source of truth for this booking. Snapshot
      // it for the confirmation screen and seed it into the bookings list so
      // My Booking and the E-Ticket can show it without waiting for (or being
      // overwritten by) a background lookup.
      current = created;
      lastCreatedBooking = created;
      _bookingsGeneration++;
      allBookings.removeWhere((b) => b.reference == created.reference);
      allBookings.insert(0, created);
      final parts = splitStudentName(trimmedName);
      _studentFirstName = parts[0];
      _studentLastName = parts[1];
      _studentId = normalizedId;
      await _saveBookingIdentity(created.reference, created.studentId);
      await _saveStudentSession(
        _studentFirstName ?? '',
        _studentLastName ?? '',
        created.studentId,
      );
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
    final name = studentName;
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
      final booking = Booking.fromBookingOut(response.booking, response.trip);
      final sessionId = _studentId;
      // Ignore a booking that arrived for an account that is no longer active.
      if (sessionId == null ||
          sessionId.isEmpty ||
          normalizeStudentId(booking.studentId) != sessionId) {
        return;
      }
      current = booking;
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

    // Dismissed history is local-only; load it before the list is rendered.
    await ensureHistoryLoaded();

    final generation = _bookingsGeneration;
    _setLoading(true);
    clearError(notify: false);
    try {
      final matches = await _apiClient.lookupBookings(studentId: normalized);
      // A response that arrives after the student switched accounts must not
      // overwrite the new student's state.
      if (_studentId != normalized) return;
      // A booking created/cancelled locally while this lookup was in flight
      // already updated the list; never replace it with the stale response.
      if (generation != _bookingsGeneration) return;

      final refreshed = matches
          .map((item) => Booking.fromBookingOut(item.booking, item.trip))
          .toList();

      // Keep the freshly created booking visible even if this lookup raced
      // the create response or the backend list is momentarily behind.
      final created = lastCreatedBooking;
      if (created != null &&
          created.reference.isNotEmpty &&
          normalizeStudentId(created.studentId) == normalized &&
          !refreshed.any((b) => b.reference == created.reference)) {
        refreshed.insert(0, created);
      }

      // Populate allBookings with ALL returned bookings (backend returns newest first)
      allBookings
        ..clear()
        ..addAll(refreshed);

      // Determine 'current' = confirmed booking on the soonest upcoming trip (for backward compat)
      current = _pickBestUpcomingConfirmed();
      // Keep the student ID (part of the session) and only update/clear the
      // booking reference.
      await _saveBookingIdentity(current?.reference, normalized);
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

  /// Public method to refresh all bookings for the current student.
  Future<void> refreshAllBookings() async {
    final id = _studentId;
    if (id != null && id.isNotEmpty) {
      await refreshCurrentBookingByStudentId(id);
    }
  }

  /// Reads the locally dismissed Booking History references once. Safe to call
  /// from any screen; repeated calls reuse the same in-flight restore.
  Future<void> ensureHistoryLoaded() {
    if (_historyRestored) return Future<void>.value();
    return _historyRestoreFuture ??= _loadDismissedHistory();
  }

  Future<void> _loadDismissedHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved =
          prefs.getStringList(_prefsDismissedHistoryKey) ?? const <String>[];
      _dismissedHistoryRefs
        ..clear()
        ..addAll(saved);
    } finally {
      _historyRestored = true;
      notifyListeners();
    }
  }

  /// Hides a single history booking from Booking History. The backend record is
  /// left untouched; only local visibility changes.
  Future<void> dismissHistoryBooking(String reference) async {
    if (reference.isEmpty) return;
    await ensureHistoryLoaded();
    if (!_dismissedHistoryRefs.add(reference)) return;
    await _persistDismissedHistory();
    notifyListeners();
  }

  /// Hides every booking currently shown in Booking History at once. This
  /// includes ended trips plus cancelled/used/boarded records that have not
  /// necessarily reached their scheduled end time.
  Future<void> clearEndedHistory() async {
    await ensureHistoryLoaded();
    var changed = false;
    for (final booking in historyBookings) {
      if (_dismissedHistoryRefs.add(booking.reference)) {
        changed = true;
      }
    }
    if (!changed) return;
    await _persistDismissedHistory();
    notifyListeners();
  }

  Future<void> _persistDismissedHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final refs = _dismissedHistoryRefs.toList()..sort();
    await prefs.setStringList(_prefsDismissedHistoryKey, refs);
  }

  /// The soonest upcoming confirmed booking, or null when none is active.
  Booking? _pickBestUpcomingConfirmed() {
    final now = DateTime.now();
    Booking? best;
    for (final booking in allBookings) {
      if (booking.status != BookingStatus.confirmed) continue;
      if (booking.trip.departure.isBefore(now)) continue;
      if (best == null ||
          booking.trip.departure.isBefore(best.trip.departure)) {
        best = booking;
      }
    }
    return best;
  }

  /// Cancel a specific booking by [reference], or the active `current` booking
  /// when no reference is given.
  Future<String?> cancel([String? reference]) async {
    Booking? booking;
    if (reference != null) {
      for (final b in allBookings) {
        if (b.reference == reference) {
          booking = b;
          break;
        }
      }
    } else {
      booking = current;
    }
    if (booking == null || booking.status != BookingStatus.confirmed) {
      return 'Nothing to cancel.';
    }
    if (booking.trip.hasEnded) {
      return 'Cancellation is no longer available; trip has ended.';
    }
    if (booking.trip.hasStarted) {
      return 'Cancellation is no longer available; trip has started.';
    }

    final cancelledReference = booking.reference;
    _setLoading(true);
    clearError(notify: false);
    try {
      final response = await _apiClient.cancelBooking(cancelledReference);
      final updated = Booking.fromBookingOut(response.booking, response.trip);
      _bookingsGeneration++;
      final index = allBookings.indexWhere(
        (b) => b.reference == cancelledReference,
      );
      if (index >= 0) {
        allBookings[index] = updated;
      }
      if (lastCreatedBooking?.reference == cancelledReference) {
        lastCreatedBooking = updated;
      }
      // Re-pick the active booking from the refreshed list.
      current = _pickBestUpcomingConfirmed();
      await _saveBookingIdentity(current?.reference, _studentId);
      await loadTrips();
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
    _disposed = true;
    _apiClient.dispose();
    super.dispose();
  }
}
