import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sb_frontend/data/booking_store.dart';
import 'package:sb_frontend/main.dart';
import 'package:sb_frontend/models/booking.dart';
import 'package:sb_frontend/models/trip.dart';
import 'package:sb_frontend/screens/student/available_trips_screen.dart';
import 'package:sb_frontend/screens/student/passenger_info_screen.dart';
import 'package:sb_frontend/screens/student_main_scaffold.dart';
import 'package:sb_frontend/services/api_client.dart';
import 'package:sb_frontend/widgets/bus_loading_screen.dart';
import 'package:sb_frontend/widgets/clay_widgets.dart';
import 'package:sb_frontend/widgets/trip_card.dart';

const String _sg = 'MSU-TCTO Sanga-Sanga';
const String _ils = 'MSU-ILS Tubig Mampallam';

Map<String, dynamic> _tripJson({
  required String id,
  required String from,
  required String to,
  required String departure,
  required String label,
  required String shift,
  required String time,
  int booked = 0,
  bool hasStarted = false,
  bool hasEnded = false,
}) => {
  'id': id,
  'fromLocation': from,
  'toLocation': to,
  'departure': departure,
  'booked': booked,
  'capacity': 30,
  'spotsLeft': 30 - booked,
  'isFull': booked >= 30,
  'hasStarted': hasStarted,
  'hasEnded': hasEnded,
  'date': departure.substring(0, 10),
  'shift': shift,
  'label': label,
  'time': time,
};

/// Builds a `/bookings/lookup`-shaped response for one student with a future
/// confirmed trip, so restored bookings are treated as active.
Map<String, dynamic> _bookingResponseFor({
  required String name,
  required String id,
  required String reference,
  String tripId = '20300102-M1-0800',
}) => {
  'booking': {
    'id': 1,
    'reference': reference,
    'trip_id': tripId,
    'student_name': name,
    'student_id': id,
    'status': 'confirmed',
    'created_at': '2026-12-01T08:00:00.000Z',
  },
  'trip': _tripJson(
    id: tripId,
    from: _sg,
    to: _ils,
    departure: '2030-01-02T08:00:00',
    label: 'M1',
    shift: 'morning',
    time: '08:00',
  ),
};

List<Map<String, dynamic>> _decemberFirstTrips() => [
  _tripJson(
    id: '20261201-M1-0800',
    from: _sg,
    to: _ils,
    departure: '2026-12-01T08:00:00',
    label: 'M1',
    shift: 'morning',
    time: '08:00',
  ),
  _tripJson(
    id: '20261201-A1-1330',
    from: _sg,
    to: _ils,
    departure: '2026-12-01T13:30:00',
    label: 'A1',
    shift: 'afternoon',
    time: '13:30',
  ),
];

List<Map<String, dynamic>> _decemberSecondTrips() => [
  _tripJson(
    id: '20261202-M2-0845',
    from: _ils,
    to: _sg,
    departure: '2026-12-02T08:45:00',
    label: 'M2',
    shift: 'morning',
    time: '08:45',
  ),
  _tripJson(
    id: '20261202-A2-1330',
    from: _sg,
    to: _ils,
    departure: '2026-12-02T13:30:00',
    label: 'A2',
    shift: 'afternoon',
    time: '13:30',
  ),
];

List<Map<String, dynamic>> _decemberFourthTrips() => [
  _tripJson(
    id: '20261204-M4-0800',
    from: _sg,
    to: _ils,
    departure: '2026-12-04T08:00:00',
    label: 'M4',
    shift: 'morning',
    time: '08:00',
  ),
  _tripJson(
    id: '20261204-A4-1330',
    from: _sg,
    to: _ils,
    departure: '2026-12-04T13:30:00',
    label: 'A4',
    shift: 'afternoon',
    time: '13:30',
  ),
];

/// Date-specific trip fixtures. Unknown dates (including weekends) have no
/// service.
List<Map<String, dynamic>> _tripsForDate(String date) {
  switch (date) {
    case '2026-12-01':
      return _decemberFirstTrips();
    case '2026-12-02':
      return _decemberSecondTrips();
    case '2026-12-04':
      return _decemberFourthTrips();
    default:
      return const <Map<String, dynamic>>[];
  }
}

class _MockBackend {
  final List<String> dateQueries = <String>[];
  final List<String> lookupStudentIds = <String>[];
  final Map<String, Map<String, dynamic>> bookingsByStudent = {};
  Map<String, dynamic> bookingResponse = {
    'booking': {
      'id': 86,
      'reference': 'SB-261201 0086',
      'trip_id': '20261201-M1-0800',
      'student_name': 'Budi B. Santoso',
      'student_id': '24-68943',
      'status': 'confirmed',
      'created_at': '2026-12-01T08:00:00.000Z',
    },
    'trip': _tripJson(
      id: '20261201-M1-0800',
      from: _sg,
      to: _ils,
      departure: '2026-12-01T08:00:00',
      label: 'M1',
      shift: 'morning',
      time: '08:00',
      booked: 18,
    ),
  };

  http.Client get client => MockClient((request) async {
    final path = request.url.path;
    final method = request.method;
    if (path == '/students/login' && method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final firstName = body['first_name'] as String? ?? '';
      final lastName = body['last_name'] as String? ?? '';
      return http.Response(
        jsonEncode({
          'id': 1,
          'student_id': body['student_id'],
          'first_name': firstName,
          'last_name': lastName,
          'full_name': '$firstName $lastName'.trim(),
          'created_at': '2026-12-01T08:00:00.000Z',
          'is_new': false,
        }),
        200,
      );
    }
    if (path == '/bookings' && method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final booking = Map<String, dynamic>.from(
        bookingResponse['booking'] as Map<String, dynamic>,
      );
      booking['student_name'] = body['student_name'];
      booking['student_id'] = body['student_id'];
      bookingResponse['booking'] = booking;
      return http.Response(jsonEncode(bookingResponse), 201);
    }
    if (path == '/bookings/lookup') {
      final studentId = request.url.queryParameters['student_id'] ?? '';
      lookupStudentIds.add(studentId);
      final match = bookingsByStudent[studentId];
      if (match == null) {
        return http.Response('[]', 200);
      }
      return http.Response(jsonEncode([match]), 200);
    }
    if (path.startsWith('/bookings/SB-') && method == 'GET') {
      return http.Response(jsonEncode(bookingResponse), 200);
    }
    if (path == '/trips') {
      final dateParam = request.url.queryParameters['date'];
      dateQueries.add(dateParam ?? '');
      if (dateParam == null || dateParam.isEmpty) {
        return http.Response(jsonEncode(_decemberFirstTrips()), 200);
      }
      return http.Response(jsonEncode(_tripsForDate(dateParam)), 200);
    }
    return http.Response('[]', 200);
  });
}

BookingStore _storeWithMock(_MockBackend backend, {DateTime? now}) {
  return BookingStore(
    apiClient: ApiClient(client: backend.client, baseUrl: 'http://test'),
    // Fixed weekday clock keeps date-dependent UI deterministic.
    clock: () => now ?? DateTime(2026, 12, 1, 9),
  );
}

Widget _wrapApp(BookingStore store) {
  return ChangeNotifierProvider<BookingStore>.value(
    value: store,
    child: const MaterialApp(home: StudentMainScaffold()),
  );
}

Widget _wrapAvailableTrips(BookingStore store) {
  return ChangeNotifierProvider<BookingStore>.value(
    value: store,
    child: const MaterialApp(home: AvailableTripsScreen()),
  );
}

/// Pumps the trips screen on a tall surface so the lazy [ListView] builds both
/// category sections instead of leaving the Afternoon section off-screen.
Future<void> _pumpAvailableTrips(
  WidgetTester tester,
  BookingStore store,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_wrapAvailableTrips(store));
  await tester.pumpAndSettle();
}

Widget _wrapSchoolBusApp(BookingStore store) {
  return ChangeNotifierProvider<BookingStore>.value(
    value: store,
    child: const SchoolBusApp(),
  );
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('BusLoadingScreen animates without overflowing a small phone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: BusLoadingScreen()));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('School Bus'), findsOneWidget);
    expect(find.text('Your campus. Your ride.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Replacing the screen must dispose the AnimationController cleanly.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SchoolBusApp starts on the main page when logged out', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(_wrapSchoolBusApp(store));
    await tester.pump();

    // The launch splash covers the session restore.
    expect(find.byType(BusLoadingScreen), findsOneWidget);
    expect(find.text('Student Log In'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.text('Your campus.\nYour ride.'), findsOneWidget);
    expect(find.widgetWithText(ClayButton, 'Book a Trip'), findsOneWidget);
    expect(find.widgetWithText(ClayButton, 'Log In'), findsOneWidget);
    expect(find.text('Student Log In'), findsNothing);
    expect(store.isLoggedIn, isFalse);
  });

  testWidgets('SchoolBusApp restores a saved student without a login flash', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'current_student_name': 'Budi B. Santoso',
      'current_student_id': '24-68943',
    });
    final backend = _MockBackend();
    backend.bookingsByStudent['24-68943'] = _bookingResponseFor(
      name: 'Budi B. Santoso',
      id: '24-68943',
      reference: 'SB-261201 0086',
    );
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(_wrapSchoolBusApp(store));
    // The first frame is the splash, never the login form.
    expect(find.text('Student Log In'), findsNothing);
    expect(find.byType(BusLoadingScreen), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('School Bus'), findsWidgets);
    expect(find.text('Signed in as'), findsOneWidget);
    expect(find.text('Budi B. Santoso'), findsOneWidget);
  });

  testWidgets(
    'viewing My Booking while logged out prompts login and opens the tab',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await tester.pumpWidget(_wrapSchoolBusApp(store));
      await tester.pumpAndSettle();
      expect(find.text('Student Log In'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('My Booking'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Log in first'), findsOneWidget);
      expect(
        find.text('Please log in first to view your booking.'),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ClayButton, 'Log In'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Student Log In'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('student_login_first_name')),
        'Budi',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_last_name')),
        'B. Santoso',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_id')),
        '24-68943',
      );
      await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
      await tester.pumpAndSettle();

      expect(store.isLoggedIn, isTrue);
      // Login returns the student to the requested destination.
      expect(find.text('No Booking Found'), findsOneWidget);
    },
  );

  testWidgets(
    'viewing My E-Ticket from the bottom nav prompts login and opens the tab',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await tester.pumpWidget(_wrapSchoolBusApp(store));
      await tester.pumpAndSettle();
      expect(find.text('Student Log In'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('E-Ticket'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Log in first'), findsOneWidget);
      expect(
        find.text('Please log in first to view your e-ticket.'),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ClayButton, 'Log In'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('student_login_first_name')),
        'Budi',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_last_name')),
        'B. Santoso',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_id')),
        '24-68943',
      );
      await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
      await tester.pumpAndSettle();

      expect(store.isLoggedIn, isTrue);
      expect(find.text('No Active E-Ticket'), findsOneWidget);
    },
  );

  testWidgets(
    'cancelling the student login prompt keeps the main page visible',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await tester.pumpWidget(_wrapSchoolBusApp(store));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('E-Ticket'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Not Now'));
      await tester.pumpAndSettle();

      expect(find.text('Your campus.\nYour ride.'), findsOneWidget);
      expect(find.text('Student Log In'), findsNothing);
      expect(store.isLoggedIn, isFalse);
    },
  );

  testWidgets('home screen exposes no staff entry point', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(_wrapApp(store));
    await tester.pumpAndSettle();

    expect(find.text('Book a Trip'), findsWidgets);
    expect(find.text('My Booking'), findsWidgets);
    expect(find.text('Staff Scanner Access'), findsNothing);
    expect(find.text('BUS STAFF'), findsNothing);
    expect(find.text('How it works'), findsOneWidget);
    // The redundant My Booking / My E-Ticket actions live in the bottom
    // navigation now; the home action row only exposes the primary action and
    // the compact browse entry.
    expect(find.text('My E-Ticket'), findsNothing);
    expect(find.widgetWithText(ClayButton, 'My E-Ticket'), findsNothing);
    expect(
      find.widgetWithText(ClayButton, 'Browse Trip Schedules'),
      findsOneWidget,
    );
  });

  testWidgets('primary My E-Ticket action opens the E-Ticket tab', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);
    await store.signIn('Budi B. Santoso', '24-68943');

    await tester.pumpWidget(_wrapApp(store));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('E-Ticket'),
      ),
    );
    await tester.pumpAndSettle();

    // The E-Ticket tab is now showing its empty state.
    expect(find.text('No Active E-Ticket'), findsOneWidget);
    expect(
      find.text('Book a trip to generate your digital boarding pass.'),
      findsOneWidget,
    );
  });

  testWidgets('main page opens first with a Log In button', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(_wrapApp(store));
    await tester.pumpAndSettle();

    expect(find.text('Your campus.\nYour ride.'), findsOneWidget);
    expect(find.widgetWithText(ClayButton, 'Log In'), findsOneWidget);
    expect(find.text('Student Log In'), findsNothing);
    expect(find.text('Staff Scanner Access'), findsNothing);
  });

  testWidgets('tapping Book a Trip while logged out prompts to log in first', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(_wrapApp(store));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ClayButton, 'Book a Trip'));
    await tester.pumpAndSettle();

    expect(find.text('Log in first'), findsOneWidget);
    expect(
      find.textContaining('Please log in first to book a trip'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(ClayButton, 'Log In'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(ClayButton, 'Log In'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text('Student Log In'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'First Name'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Last Name'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'ID Number'), findsOneWidget);
  });

  testWidgets(
    'logging in with First Name, Last Name, and ID enables booking and persists across reloads',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await tester.pumpWidget(_wrapApp(store));
      await tester.pumpAndSettle();

      // Log in.
      await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('student_login_first_name')),
        'Budi',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_last_name')),
        'B. Santoso',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_id')),
        '24-68943',
      );
      await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Budi B. Santoso'), findsWidgets);
      expect(find.text('24-68943'), findsWidgets);
      expect(find.text('Log Out'), findsOneWidget);

      // Booking should now be allowed.
      await tester.tap(find.widgetWithText(ClayButton, 'Book a Trip'));
      await tester.pumpAndSettle();
      expect(find.text('Available Trips'), findsOneWidget);

      await tester.ensureVisible(
        find.widgetWithText(ClayButton, 'Book Trip').first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ClayButton, 'Book Trip').first);
      await tester.pumpAndSettle();
      expect(find.text('Passenger Information'), findsOneWidget);

      // Passenger details come from the logged-in student session, not demo
      // defaults.
      final passengerNameField = tester.widget<TextField>(
        find.byKey(const Key('passenger_info_name')),
      );
      expect(passengerNameField.controller?.text, 'Budi B. Santoso');
      final passengerIdField = tester.widget<TextField>(
        find.byKey(const Key('passenger_info_id')),
      );
      expect(passengerIdField.controller?.text, '24-68943');

      await tester.ensureVisible(
        find.widgetWithText(ClayButton, 'Confirm Booking'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ClayButton, 'Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Booking Confirmation'), findsOneWidget);

      expect(store.current, isNotNull);
      expect(store.current!.studentId, '24-68943');

      // Session persists across a reload.
      final reloadedBackend = _MockBackend();
      final reloaded = _storeWithMock(reloadedBackend);
      addTearDown(reloaded.dispose);
      await reloaded.initialize();
      expect(reloaded.isLoggedIn, isTrue);
      expect(reloaded.studentName, 'Budi B. Santoso');
      expect(reloaded.studentId, '24-68943');
    },
  );

  test('calendar predicate disables Saturdays and Sundays', () {
    expect(isBookableWeekday(DateTime(2026, 12, 1)), isTrue); // Tue
    expect(isBookableWeekday(DateTime(2026, 12, 4)), isTrue); // Fri
    expect(isBookableWeekday(DateTime(2026, 12, 5)), isFalse); // Sat
    expect(isBookableWeekday(DateTime(2026, 12, 6)), isFalse); // Sun
    expect(isBookableWeekday(DateTime(2026, 12, 7)), isTrue); // Mon
  });

  test('nextBookableWeekday skips weekends and strips the time', () {
    // A weekday is returned unchanged (and normalized to midnight).
    expect(nextBookableWeekday(DateTime(2026, 12, 1)), DateTime(2026, 12, 1));
    expect(
      nextBookableWeekday(DateTime(2026, 12, 4, 23, 59)),
      DateTime(2026, 12, 4),
    );
    // Saturday and Sunday roll forward to Monday.
    expect(nextBookableWeekday(DateTime(2026, 12, 5)), DateTime(2026, 12, 7));
    expect(nextBookableWeekday(DateTime(2026, 12, 6)), DateTime(2026, 12, 7));
  });

  test(
    'BookingStore loads by date, filters shifts, and clears selection',
    () async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);

      // Selecting a date sends ?date= to the API.
      await store.loadTrips(forDate: DateTime(2026, 12, 1));
      expect(store.selectedDate, DateTime(2026, 12, 1));
      expect(backend.dateQueries.last, '2026-12-01');
      expect(store.visibleTrips.length, 2);

      // The shift filter is applied client-side.
      store.setShiftFilter(TripShiftFilter.morning);
      expect(store.visibleTrips.length, 1);
      expect(store.visibleTrips.first.label, 'M1');
      expect(store.visibleTrips.first.shift, 'morning');

      store.setShiftFilter(TripShiftFilter.all);
      expect(store.visibleTrips.length, 2);

      // A weekend date (Sat 2026-12-05) returns an empty list, not an error.
      await store.selectDate(DateTime(2026, 12, 5));
      expect(store.selectedDate, DateTime(2026, 12, 5));
      expect(backend.dateQueries.last, '2026-12-05');
      expect(store.visibleTrips, isEmpty);
      expect(store.offlineError, isFalse);

      // Clearing the selection reloads all upcoming weekdays.
      await store.selectDate(null);
      expect(store.selectedDate, isNull);
      expect(backend.dateQueries.last, '');
      expect(store.visibleTrips.length, 2);
    },
  );

  test(
    'history includes cancelled and used/boarded bookings even before their trip ends',
    () async {
      final store = _storeWithMock(_MockBackend());
      addTearDown(store.dispose);
      await store.ensureHistoryLoaded();

      Trip makeTrip(String id, {required bool ended}) => Trip(
        id: id,
        from: _sg,
        to: _ils,
        departure: ended ? DateTime(2026, 1, 2, 8) : DateTime(2030, 1, 2, 8),
        booked: 0,
        spotsLeft: 30,
        isFull: false,
        hasStarted: ended,
        hasEnded: ended,
      );

      Booking makeBooking(
        String ref,
        BookingStatus status, {
        required bool ended,
      }) => Booking(
        reference: ref,
        studentName: 'Budi B. Santoso',
        studentId: '24-68943',
        trip: makeTrip('trip-$ref', ended: ended),
        status: status,
      );

      final active = makeBooking(
        'SB-ACTIVE',
        BookingStatus.confirmed,
        ended: false,
      );
      final endedConfirmed = makeBooking(
        'SB-ENDED',
        BookingStatus.confirmed,
        ended: true,
      );
      final cancelled = makeBooking(
        'SB-CANCELLED',
        BookingStatus.cancelled,
        ended: false,
      );
      final used = makeBooking('SB-USED', BookingStatus.used, ended: false);
      final boarded = makeBooking(
        'SB-BOARDED',
        BookingStatus.boarded,
        ended: false,
      );

      store.allBookings.addAll([
        active,
        endedConfirmed,
        cancelled,
        used,
        boarded,
      ]);

      // Only the confirmed, not-yet-ended booking is active.
      expect(store.activeBookings.map((b) => b.reference), ['SB-ACTIVE']);

      // Cancelled, used, boarded and ended bookings all live in history,
      // including the cancelled one whose trip has not ended yet.
      expect(store.historyBookings.map((b) => b.reference), [
        'SB-ENDED',
        'SB-CANCELLED',
        'SB-USED',
        'SB-BOARDED',
      ]);
      expect(store.activeBookings.contains(cancelled), isFalse);
      expect(store.activeBookings.contains(used), isFalse);

      // Active and history never overlap and together cover every booking.
      final activeRefs =
          store.activeBookings.map((b) => b.reference).toSet();
      final historyRefs =
          store.historyBookings.map((b) => b.reference).toSet();
      expect(activeRefs.intersection(historyRefs), isEmpty);
      expect(
        activeRefs.union(historyRefs),
        store.allBookings.map((b) => b.reference).toSet(),
      );

      // Hiding a history entry only affects local history visibility.
      await store.dismissHistoryBooking('SB-CANCELLED');
      expect(store.historyBookings.map((b) => b.reference), [
        'SB-ENDED',
        'SB-USED',
        'SB-BOARDED',
      ]);
      expect(store.activeBookings.map((b) => b.reference), ['SB-ACTIVE']);
    },
  );

  testWidgets(
    'AvailableTripsScreen defaults to today and groups trips by category',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await _pumpAvailableTrips(tester, store);

      // Strictly today's date is selected and queried.
      expect(store.selectedDate, DateTime(2026, 12, 1));
      expect(backend.dateQueries.last, '2026-12-01');
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Tomorrow'), findsOneWidget);
      expect(find.byKey(const Key('pick-date-button')), findsOneWidget);
      expect(find.text('Dec 1'), findsOneWidget);

      // Today's trips are grouped into Morning and Afternoon categories.
      expect(find.byKey(const Key('section-morning')), findsOneWidget);
      expect(find.byKey(const Key('section-afternoon')), findsOneWidget);
      expect(find.text('M1 · Morning'), findsOneWidget);
      expect(find.text('A1 · Afternoon'), findsOneWidget);

      // No other day's trips are mixed in.
      expect(find.text('M2 · Morning'), findsNothing);
      expect(find.text('A2 · Afternoon'), findsNothing);

      // The chips focus a single category.
      await tester.tap(find.byKey(const Key('shift-filter-morning')));
      await tester.pumpAndSettle();
      expect(find.text('M1 · Morning'), findsOneWidget);
      expect(find.text('A1 · Afternoon'), findsNothing);
      expect(find.byKey(const Key('section-morning')), findsOneWidget);
      expect(find.byKey(const Key('section-afternoon')), findsNothing);

      await tester.tap(find.byKey(const Key('shift-filter-afternoon')));
      await tester.pumpAndSettle();
      expect(find.text('A1 · Afternoon'), findsOneWidget);
      expect(find.text('M1 · Morning'), findsNothing);

      await tester.tap(find.byKey(const Key('shift-filter-all')));
      await tester.pumpAndSettle();
      expect(find.text('M1 · Morning'), findsOneWidget);
      expect(find.text('A1 · Afternoon'), findsOneWidget);
    },
  );

  testWidgets("Tomorrow shows only tomorrow's trips", (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await _pumpAvailableTrips(tester, store);

    await tester.tap(find.byKey(const Key('date-tomorrow')));
    await tester.pumpAndSettle();

    expect(store.selectedDate, DateTime(2026, 12, 2));
    expect(backend.dateQueries.last, '2026-12-02');
    expect(find.text('M2 · Morning'), findsOneWidget);
    expect(find.text('A2 · Afternoon'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsNothing);
    expect(find.text('A1 · Afternoon'), findsNothing);
  });

  testWidgets("picking a date shows only that date's trips", (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await _pumpAvailableTrips(tester, store);

    await tester.tap(find.byKey(const Key('pick-date-button')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    // Friday, Dec 4 (weekends are disabled).
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(store.selectedDate, DateTime(2026, 12, 4));
    expect(backend.dateQueries.last, '2026-12-04');
    expect(find.text('M4 · Morning'), findsOneWidget);
    expect(find.text('A4 · Afternoon'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsNothing);
  });

  testWidgets('weekend shows the no-service card with a Pick a date action', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    // Saturday, Dec 5, 2026.
    final store = _storeWithMock(backend, now: DateTime(2026, 12, 5, 9));
    addTearDown(store.dispose);

    await _pumpAvailableTrips(tester, store);

    expect(store.selectedDate, DateTime(2026, 12, 5));
    expect(backend.dateQueries.last, '2026-12-05');
    expect(find.text('No bus trips on weekends'), findsOneWidget);
    expect(
      find.text('The bus runs Monday to Friday only. Please pick a weekday.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('weekend-pick-date')), findsOneWidget);
    expect(find.text('Show all dates'), findsNothing);
    expect(find.text('M1 · Morning'), findsNothing);

    // The card action opens the weekday-only calendar.
    await tester.tap(find.byKey(const Key('weekend-pick-date')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    // Dismissing leaves the weekend date (and its empty state) untouched.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.selectedDate, DateTime(2026, 12, 5));
    expect(find.text('No bus trips on weekends'), findsOneWidget);
  });

  Trip trip({
    String id = '20261201-M1-0800',
    String from = _sg,
    String to = _ils,
    DateTime? departure,
    String label = 'M1',
    String shift = 'morning',
    int booked = 18,
    bool hasStarted = false,
    bool hasEnded = false,
  }) => Trip(
    id: id,
    from: from,
    to: to,
    departure: departure ?? DateTime(2026, 12, 1, 8),
    booked: booked,
    label: label,
    shift: shift,
    time: '08:00',
    spotsLeft: Trip.capacity - booked,
    isFull: booked >= Trip.capacity,
    hasStarted: hasStarted,
    hasEnded: hasEnded,
  );

  Future<void> pumpTripCard(WidgetTester tester, Trip trip) async {
    // Narrow phone surface: anything that would overflow must fail here.
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TripCard(trip: trip, onBook: () {}),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets(
    'TripCard shows label, shift, date and time window without overflow',
    (WidgetTester tester) async {
      await pumpTripCard(tester, trip());

      expect(find.text('M1 · Morning'), findsOneWidget);
      expect(find.text('Tue, Dec 1, 2026'), findsOneWidget);
      expect(find.text('8:00 AM – 8:30 AM'), findsOneWidget);
      expect(find.text('MSU-TCTO Sanga-Sanga'), findsOneWidget);
      expect(find.text('MSU-ILS Tubig Mampallam'), findsOneWidget);
      expect(find.text('18 / 30 booked'), findsOneWidget);
      expect(find.text('12 spots available'), findsOneWidget);
      expect(find.text('Book Trip'), findsOneWidget);
    },
  );

  testWidgets(
    'TripCard stacks date above the time window without ellipsizing',
    (WidgetTester tester) async {
      await pumpTripCard(tester, trip());

      // The date and the window are separate lines. `find.text` matches the
      // Text data even when it is visually clipped, so check the rendered
      // paragraph directly: an ellipsized/clamped window reports
      // didExceedMaxLines == true.
      final window = tester.renderObject<RenderParagraph>(
        find.text('8:00 AM – 8:30 AM'),
      );
      expect(window.didExceedMaxLines, isFalse);

      final dateTop = tester.getTopLeft(find.text('Tue, Dec 1, 2026')).dy;
      final windowTop = tester.getTopLeft(find.text('8:00 AM – 8:30 AM')).dy;
      expect(windowTop, greaterThan(dateTop));

      // Both meta badges remain visible alongside the stacked date/time.
      expect(find.text('M1 · Morning'), findsOneWidget);
      expect(find.text('AVAILABLE'), findsOneWidget);
    },
  );

  testWidgets('TripCard parses schedule fields from the backend JSON', (
    WidgetTester tester,
  ) async {
    final parsed = Trip.fromJson(
      _tripJson(
        id: '20261201-A6-1715',
        from: _ils,
        to: _sg,
        departure: '2026-12-01T17:15:00',
        label: 'A6',
        shift: 'afternoon',
        time: '17:15',
        booked: 30,
      ),
    );

    await pumpTripCard(tester, parsed);

    expect(find.text('A6 · Afternoon'), findsOneWidget);
    // A6 is the 15-minute trip: 17:15-17:30.
    expect(find.text('Tue, Dec 1, 2026'), findsOneWidget);
    expect(find.text('5:15 PM – 5:30 PM'), findsOneWidget);
    expect(find.text('FULLY BOOKED'), findsOneWidget);
    expect(find.text('Fully Booked'), findsOneWidget);
  });

  test('Trip falls back to deriving shift and label when absent', () {
    final derived = Trip.fromJson(const {
      'id': '20261201-M2-0845',
      'fromLocation': _ils,
      'toLocation': _sg,
      'departure': '2026-12-01T08:45:00',
      'booked': 0,
      'capacity': 30,
    });

    expect(derived.label, 'M2');
    expect(derived.shift, 'morning');
    expect(derived.spotsLeft, 30);
    expect(derived.scheduleTitle, 'M2 · Morning');
  });

  test('Trip falls back to date + time when departure is missing', () {
    final parsed = Trip.fromJson(const {
      'id': '20261208-A1-1330',
      'fromLocation': _sg,
      'toLocation': _ils,
      'date': '2026-12-08',
      'time': '13:30',
      'booked': 0,
      'capacity': 30,
      'label': 'A1',
      'shift': 'afternoon',
    });

    // No `departure` field: build the start from `date` + `time` instead of
    // silently defaulting to "now", so the date/time card keeps its schedule.
    expect(parsed.departure, DateTime(2026, 12, 8, 13, 30));
    expect(parsed.dateLabel, 'Tue, Dec 8, 2026');
    expect(parsed.windowLabel, '1:30 PM – 2:00 PM');
  });

  test('BookingStore.normalizeStudentId trims, collapses and uppercases', () {
    expect(BookingStore.normalizeStudentId('  24-68943  '), '24-68943');
    expect(BookingStore.normalizeStudentId('  AB   12 c\t'), 'AB 12 C');
  });

  test('BookingStore.isValidStudentId enforces the strict ID format', () {
    expect(BookingStore.isValidStudentId('24-68943'), isTrue);
    expect(BookingStore.isValidStudentId('  24-68943  '), isTrue);
    expect(BookingStore.isValidStudentId('19-1786'), isFalse);
    expect(BookingStore.isValidStudentId('24-689'), isFalse);
    expect(BookingStore.isValidStudentId('2468943'), isFalse);
    expect(BookingStore.isValidStudentId('24-689432'), isFalse);
    expect(BookingStore.isValidStudentId('24-68A43'), isFalse);
    expect(BookingStore.isValidStudentId(''), isFalse);
  });

  test(
    'BookingStore sign in requires a name and ID and persists the session',
    () async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      expect(await store.signIn('', '24-68943'), isNotNull);
      expect(await store.signIn('Budi', '   '), isNotNull);
      expect(store.isLoggedIn, isFalse);

      expect(await store.signIn('  Budi B. Santoso ', '  24-68943  '), isNull);
      expect(store.studentName, 'Budi B. Santoso');
      expect(store.studentId, '24-68943');
      expect(store.isLoggedIn, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('current_student_name'), 'Budi B. Santoso');
      expect(prefs.getString('current_student_id'), '24-68943');

      final reloadedBackend = _MockBackend();
      final reloaded = _storeWithMock(reloadedBackend);
      addTearDown(reloaded.dispose);
      await reloaded.initialize();
      expect(reloaded.isLoggedIn, isTrue);
      expect(reloaded.studentName, 'Budi B. Santoso');
      expect(reloaded.studentId, '24-68943');
    },
  );

  test('BookingStore sign out clears the persisted student session', () async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await store.signIn('Budi B. Santoso', '24-68943');
    expect(store.isLoggedIn, isTrue);
    await store.signOut();
    expect(store.isLoggedIn, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('current_student_name'), isNull);
    expect(prefs.getString('current_student_id'), isNull);
  });

  test(
    'restart restores the saved student and reloads their booking',
    () async {
      final first = _MockBackend();
      final store = _storeWithMock(first);
      addTearDown(store.dispose);
      await store.signIn('Budi B. Santoso', '24-68943');

      final backend = _MockBackend();
      backend.bookingsByStudent['24-68943'] = _bookingResponseFor(
        name: 'Budi B. Santoso',
        id: '24-68943',
        reference: 'SB-A',
      );
      final reloaded = _storeWithMock(backend);
      addTearDown(reloaded.dispose);
      await reloaded.initialize();

      expect(reloaded.isLoggedIn, isTrue);
      expect(reloaded.studentName, 'Budi B. Santoso');
      expect(reloaded.studentId, '24-68943');
      expect(backend.lookupStudentIds, contains('24-68943'));
      expect(reloaded.current?.reference, 'SB-A');
      expect(reloaded.current?.studentId, '24-68943');
    },
  );

  test(
    'switching students clears the previous booking and loads the new one',
    () async {
      final backend = _MockBackend();
      backend.bookingsByStudent['24-68943'] = _bookingResponseFor(
        name: 'Budi B. Santoso',
        id: '24-68943',
        reference: 'SB-A',
      );
      backend.bookingsByStudent['25-12345'] = _bookingResponseFor(
        name: 'Maria L. Cruz',
        id: '25-12345',
        reference: 'SB-B',
      );
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await store.signIn('Budi B. Santoso', '24-68943');
      await store.refreshCurrentBookingByStudentId('24-68943');
      expect(store.current?.reference, 'SB-A');

      await store.signIn('Maria L. Cruz', '25-12345');
      // Student A's booking must never survive the switch.
      expect(store.current?.studentId, isNot('24-68943'));
      expect(store.studentName, 'Maria L. Cruz');
      expect(store.studentId, '25-12345');

      await store.refreshCurrentBookingByStudentId('25-12345');
      expect(store.current?.reference, 'SB-B');
      expect(store.current?.studentId, '25-12345');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('current_student_name'), 'Maria L. Cruz');
      expect(prefs.getString('current_student_id'), '25-12345');
      expect(prefs.getString('current_booking_reference'), 'SB-B');
    },
  );

  test('signing back in as the first student reloads their booking', () async {
    final backend = _MockBackend();
    backend.bookingsByStudent['24-68943'] = _bookingResponseFor(
      name: 'Budi B. Santoso',
      id: '24-68943',
      reference: 'SB-A',
    );
    backend.bookingsByStudent['25-12345'] = _bookingResponseFor(
      name: 'Maria L. Cruz',
      id: '25-12345',
      reference: 'SB-B',
    );
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await store.signIn('Budi B. Santoso', '24-68943');
    await store.refreshCurrentBookingByStudentId('24-68943');
    expect(store.current?.reference, 'SB-A');

    await store.signIn('Maria L. Cruz', '25-12345');
    await store.refreshCurrentBookingByStudentId('25-12345');
    expect(store.current?.reference, 'SB-B');

    await store.signIn('Budi B. Santoso', '24-68943');
    await store.refreshCurrentBookingByStudentId('24-68943');
    expect(store.current?.reference, 'SB-A');
    expect(store.current?.studentId, '24-68943');
  });

  test('sign out clears the cached booking and persisted reference', () async {
    final backend = _MockBackend();
    backend.bookingsByStudent['24-68943'] = _bookingResponseFor(
      name: 'Budi B. Santoso',
      id: '24-68943',
      reference: 'SB-A',
    );
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await store.signIn('Budi B. Santoso', '24-68943');
    await store.refreshCurrentBookingByStudentId('24-68943');
    expect(store.current, isNotNull);

    await store.signOut();
    expect(store.current, isNull);
    expect(store.isLoggedIn, isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('current_student_name'), isNull);
    expect(prefs.getString('current_student_id'), isNull);
    expect(prefs.getString('current_booking_reference'), isNull);
  });

  test('a saved booking reference from another student is ignored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'current_student_name': 'Maria L. Cruz',
      'current_student_id': '25-12345',
      'current_booking_reference': 'SB-A',
    });
    final backend = _MockBackend();
    backend.bookingsByStudent['25-12345'] = _bookingResponseFor(
      name: 'Maria L. Cruz',
      id: '25-12345',
      reference: 'SB-B',
    );
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await store.initialize();

    expect(store.studentId, '25-12345');
    expect(store.current?.reference, 'SB-B');
    expect(store.current?.studentId, '25-12345');
  });

  test('BookingStore blocks booking until a student is logged in', () async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    final booking = trip();
    expect(await store.book(booking, 'Budi B. Santoso', '24-68943'), isNotNull);
    expect(store.current, isNull);
  });

  test('Trip status uses full datetime and parses hasEnded', () {
    final futureJson =
        _tripJson(
            id: '20300102-M1-0800',
            from: _sg,
            to: _ils,
            departure: '2030-01-02T08:00:00',
            label: 'M1',
            shift: 'morning',
            time: '08:00',
          )
          ..remove('hasStarted')
          ..remove('hasEnded');
    final future = Trip.fromJson(futureJson);
    expect(future.hasStarted, isFalse);
    expect(future.hasEnded, isFalse);
    expect(future.endDt, DateTime(2030, 1, 2, 8, 30));

    final pastJson =
        _tripJson(
            id: '20200102-M1-0800',
            from: _sg,
            to: _ils,
            departure: '2020-01-02T08:00:00',
            label: 'M1',
            shift: 'morning',
            time: '08:00',
          )
          ..remove('hasStarted')
          ..remove('hasEnded');
    final past = Trip.fromJson(pastJson);
    expect(past.hasStarted, isTrue);
    expect(past.hasEnded, isTrue);

    final flagged = Trip.fromJson(
      _tripJson(
        id: '20261201-M1-0800',
        from: _sg,
        to: _ils,
        departure: '2026-12-01T08:00:00',
        label: 'M1',
        shift: 'morning',
        time: '08:00',
        hasEnded: true,
      ),
    );
    expect(flagged.hasEnded, isTrue);
  });

  testWidgets('TripCard shows Trip Ended and disables booking', (
    WidgetTester tester,
  ) async {
    await pumpTripCard(tester, trip(hasEnded: true));

    expect(find.text('TRIP ENDED'), findsOneWidget);
    expect(find.text('Trip Ended'), findsOneWidget);

    final button = tester.widget<ClayButton>(
      find.widgetWithText(ClayButton, 'Trip Ended'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('TripCard shows In Progress while the trip is started', (
    WidgetTester tester,
  ) async {
    await pumpTripCard(tester, trip(hasStarted: true));

    expect(find.text('IN PROGRESS'), findsOneWidget);
    expect(find.text('Trip Started'), findsOneWidget);
    expect(find.text('Book Trip'), findsNothing);
  });

  testWidgets(
    'Passenger Information pre-fills the logged-in student and labels the switch action',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);
      await store.signIn('Budi B. Santoso', '24-68943');

      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider<BookingStore>.value(
          value: store,
          child: MaterialApp(home: PassengerInfoScreen(trip: trip())),
        ),
      );
      await tester.pumpAndSettle();

      final nameField = tester.widget<TextField>(
        find.byKey(const Key('passenger_info_name')),
      );
      expect(nameField.controller?.text, 'Budi B. Santoso');
      final idField = tester.widget<TextField>(
        find.byKey(const Key('passenger_info_id')),
      );
      expect(idField.controller?.text, '24-68943');

      // The old demo passenger must never leak into the form.
      expect(find.text('Amina A. Hassan'), findsNothing);
      expect(find.text('24-01482'), findsNothing);

      expect(find.text('Switch Student Account'), findsOneWidget);
    },
  );

  testWidgets(
    'home account card labels the switch action Switch Student Account',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);
      await store.signIn('Budi B. Santoso', '24-68943');

      await tester.pumpWidget(_wrapApp(store));
      await tester.pumpAndSettle();

      expect(find.text('Signed in as'), findsOneWidget);
      expect(find.text('Switch Student Account'), findsOneWidget);
      expect(find.text('Switch Student'), findsNothing);
    },
  );

  testWidgets('Passenger Information updates when switching student accounts', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);
    await store.signIn('Budi B. Santoso', '24-68943');

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<BookingStore>.value(
        value: store,
        child: MaterialApp(home: PassengerInfoScreen(trip: trip())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi B. Santoso'), findsOneWidget);
    expect(find.text('24-68943'), findsOneWidget);

    await tester.tap(find.text('Switch Student Account'));
    await tester.pumpAndSettle();
    expect(find.text('Student Log In'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('student_login_first_name')),
      'Maria',
    );
    await tester.enterText(
      find.byKey(const Key('student_login_last_name')),
      'L. Cruz',
    );
    await tester.enterText(
      find.byKey(const Key('student_login_id')),
      '25-12345',
    );
    await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
    await tester.pumpAndSettle();

    final nameField = tester.widget<TextField>(
      find.byKey(const Key('passenger_info_name')),
    );
    expect(nameField.controller?.text, 'Maria L. Cruz');
    final idField = tester.widget<TextField>(
      find.byKey(const Key('passenger_info_id')),
    );
    expect(idField.controller?.text, '25-12345');
    expect(store.studentName, 'Maria L. Cruz');
    expect(store.studentId, '25-12345');
  });

  testWidgets(
    'student login rejects a malformed ID number with Invalid ID number',
    (WidgetTester tester) async {
      final backend = _MockBackend();
      final store = _storeWithMock(backend);
      addTearDown(store.dispose);

      await tester.pumpWidget(_wrapApp(store));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('student_login_first_name')),
        'Budi',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_last_name')),
        'B. Santoso',
      );
      await tester.enterText(
        find.byKey(const Key('student_login_id')),
        '19-1786',
      );
      await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid ID number'), findsOneWidget);
      expect(find.text('Student Log In'), findsOneWidget);
      expect(store.isLoggedIn, isFalse);
    },
  );

  testWidgets('student ID input inserts a dash after the first two digits', (
    WidgetTester tester,
  ) async {
    final backend = _MockBackend();
    final store = _storeWithMock(backend);
    addTearDown(store.dispose);

    await tester.pumpWidget(_wrapApp(store));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
    await tester.pumpAndSettle();

    final idFinder = find.byKey(const Key('student_login_id'));
    TextFormField idField() => tester.widget<TextFormField>(idFinder);

    await tester.enterText(idFinder, '2');
    await tester.pump();
    expect(idField().controller?.text, '2');

    await tester.enterText(idFinder, '24');
    await tester.pump();
    expect(idField().controller?.text, '24-');

    await tester.enterText(idFinder, '2468943');
    await tester.pump();
    expect(idField().controller?.text, '24-68943');

    // Letters stay in the field so validation still rejects them.
    await tester.enterText(idFinder, '24-68A43');
    await tester.pump();
    expect(idField().controller?.text, '24-68A43');

    await tester.enterText(
      find.byKey(const Key('student_login_first_name')),
      'Budi',
    );
    await tester.enterText(
      find.byKey(const Key('student_login_last_name')),
      'B. Santoso',
    );
    await tester.tap(find.widgetWithText(ClayButton, 'Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid ID number'), findsOneWidget);
    expect(store.isLoggedIn, isFalse);
  });
}
