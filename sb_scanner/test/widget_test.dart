import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sb_scanner/data/scanner_store.dart';
import 'package:sb_scanner/main.dart';
import 'package:sb_scanner/screens/scanner_home_screen.dart';
import 'package:sb_scanner/screens/scan_history_screen.dart';
import 'package:sb_scanner/screens/scan_result_screen.dart';
import 'package:sb_scanner/screens/select_trip_screen.dart';
import 'package:sb_scanner/models/booking.dart';
import 'package:sb_scanner/models/scan_history.dart';
import 'package:sb_scanner/models/scan_result.dart';
import 'package:sb_scanner/models/trip.dart';
import 'package:sb_scanner/services/api_client.dart';
import 'package:sb_scanner/widgets/bus_loading_screen.dart';
import 'package:sb_scanner/widgets/clay_widgets.dart';
import 'package:sb_scanner/widgets/offline_notice_card.dart';

const String _sg = 'MSU-TCTO Sanga-Sanga';
const String _ils = 'MSU-ILS Tubig Mampallam';

/// Fixed "today" so tests never depend on the real calendar. 2026-12-01 is a
/// Tuesday, and 2026-12-05 is the following Saturday.
final DateTime _today = DateTime(2026, 12, 1, 8, 0);
final String _todayDate = '2026-12-01';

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

List<Map<String, dynamic>> _trips() => [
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

/// Today's trips plus one trip from a future day, used to prove the
/// loader only keeps today's schedule.
List<Map<String, dynamic>> _mixedTrips() => [
  _trips().first,
  _trips().last,
  _tripJson(
    id: '20261202-A2-1415',
    from: _sg,
    to: _ils,
    departure: '2026-12-02T14:15:00',
    label: 'A2',
    shift: 'afternoon',
    time: '14:15',
  ),
];

/// Mock backend: serves trips (default: today's schedule) and returns a
/// 'valid' scan for any reference unless a reference is quoted as 'OFFLINE'.
http.Client _mockClient({
  void Function(http.Request)? onRequest,
  List<Map<String, dynamic>>? trips,
  List<Map<String, dynamic>> Function(String? date)? tripsForDate,
}) => MockClient((request) async {
  onRequest?.call(request);
  if (request.url.path == '/trips') {
    final requestedDate = request.url.queryParameters['date'];
    final data = tripsForDate?.call(requestedDate) ?? trips ?? _trips();
    return http.Response(jsonEncode(data), 200);
  }
  if (request.url.path == '/staff/scan') {
    final ref = request.url.queryParameters['reference'] ?? '';
    if (ref == 'OFFLINE') {
      throw http.ClientException('connection refused');
    }
    return http.Response(
      jsonEncode({
        'result': 'valid',
        'message': 'Valid ticket. Proceed to confirm boarding.',
        'booking': {
          'id': 1,
          'reference': ref,
          'tripId': '20261201-M1-0800',
          'studentName': 'Amina A. Hassan',
          'studentId': '24-01482',
          'status': 'confirmed',
          'createdAt': '2026-12-01T07:00:00',
          'trip': _tripJson(
            id: '20261201-M1-0800',
            from: _sg,
            to: _ils,
            departure: '2026-12-01T08:00:00',
            label: 'M1',
            shift: 'morning',
            time: '08:00',
          ),
        },
        'trip': _tripJson(
          id: '20261201-M1-0800',
          from: _sg,
          to: _ils,
          departure: '2026-12-01T08:00:00',
          label: 'M1',
          shift: 'morning',
          time: '08:00',
        ),
      }),
      200,
    );
  }
  if (request.url.path == '/staff/confirm-boarding') {
    final ref = request.url.queryParameters['reference'] ?? '';
    return http.Response(
      jsonEncode({
        'ok': true,
        'message': 'Boarding confirmed successfully.',
        'booking': {
          'id': 1,
          'reference': ref,
          'tripId': '20261201-M1-0800',
          'studentName': 'Amina A. Hassan',
          'studentId': '24-01482',
          'status': 'used',
          'createdAt': '2026-12-01T07:00:00',
          'trip': _tripJson(
            id: '20261201-M1-0800',
            from: _sg,
            to: _ils,
            departure: '2026-12-01T08:00:00',
            label: 'M1',
            shift: 'morning',
            time: '08:00',
          ),
        },
        'trip': _tripJson(
          id: '20261201-M1-0800',
          from: _sg,
          to: _ils,
          departure: '2026-12-01T08:00:00',
          label: 'M1',
          shift: 'morning',
          time: '08:00',
        ),
      }),
      200,
    );
  }
  return http.Response('Not Found', 404);
});

ScannerStore _storeWithMock({
  DateTime Function()? now,
  List<Map<String, dynamic>>? trips,
  List<Map<String, dynamic>> Function(String? date)? tripsForDate,
  void Function(http.Request)? onRequest,
}) => ScannerStore(
  apiClient: ApiClient(
    client: _mockClient(
      onRequest: onRequest,
      trips: trips,
      tripsForDate: tripsForDate,
    ),
    baseUrl: 'http://test',
  ),
  now: now,
);

Future<void> _pumpSelectTripScreen(
  WidgetTester tester,
  ScannerStore store,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<ScannerStore>.value(
      value: store,
      child: const MaterialApp(home: SelectTripScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('app boots into trip selection with no PIN screen', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    // Trips are listed directly; there is no login/PIN gate.
    expect(find.text('Select Trip for Boarding'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsOneWidget);
    expect(find.text('A1 · Afternoon'), findsOneWidget);
    expect(find.text('No trips scheduled for today'), findsNothing);
    expect(find.textContaining('PIN'), findsNothing);
    expect(find.textContaining('password', findRichText: true), findsNothing);
  });

  testWidgets('scanner home opens without any login step', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock();
    addTearDown(store.dispose);
    store.setStaffTrip(store.trips.isNotEmpty ? store.trips.first : null);

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: const MaterialApp(home: ScannerHomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Scan E-Ticket'), findsOneWidget);
    expect(find.text('Enter Reference Manually'), findsOneWidget);
    expect(find.textContaining('PIN'), findsNothing);
    // No trip selected: the scanner runs in general-verification mode.
    expect(find.textContaining('general mode'), findsOneWidget);
    expect(find.textContaining('Choose the bus trip'), findsNothing);

    // Manual entry stays available without a selected trip.
    await tester.tap(find.text('Enter Reference Manually'));
    await tester.pumpAndSettle();
    expect(
      find.text('Type the booking reference shown on the student\'s e-ticket.'),
      findsOneWidget,
    );
  });

  test('ScannerStore scans and surfaces offline errors', () async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    await store.loadTrips();
    expect(store.trips.length, 2);

    store.setStaffTrip(store.trips.first);
    final ok = await store.scanReference('SB-261201 0086');
    expect(ok.result.name, 'valid');
    expect(store.offlineError, isFalse);

    final offline = await store.scanReference('OFFLINE');
    expect(offline.result.name, 'notFound');
    expect(store.offlineError, isTrue);
    expect(store.errorMessage, isNotNull);
  });

  test(
    'ScannerStore scans without a selected trip when no trips exist',
    () async {
      String? sentStaffTripId;
      final store = _storeWithMock(
        now: () => _today,
        onRequest: (request) {
          if (request.url.path == '/staff/scan') {
            sentStaffTripId = request.url.queryParameters['staff_trip_id'];
          }
        },
      );
      addTearDown(store.dispose);

      // Deliberately do not load trips: this simulates a day with no schedule.
      expect(store.trips, isEmpty);
      expect(store.staffTrip, isNull);

      final result = await store.scanReference('SB-261201 0086');

      expect(result.result, ScanResult.valid);
      expect(result.booking, isNotNull);
      expect(result.trip, isNotNull);
      // No trip context is sent, so the backend skips wrong-trip matching.
      expect(sentStaffTripId, isNull);
      expect(store.errorMessage, isNull);
    },
  );

  test(
    'ScannerStore blocks scans when trips exist but none is selected',
    () async {
      var scanRequests = 0;
      final store = _storeWithMock(
        now: () => _today,
        onRequest: (request) {
          if (request.url.path == '/staff/scan') scanRequests++;
        },
      );
      addTearDown(store.dispose);

      await store.loadTrips();
      expect(store.trips, isNotEmpty);
      expect(store.staffTrip, isNull);

      final result = await store.scanReference('SB-261201 0086');

      expect(result.result, ScanResult.notFound);
      expect(result.message.toLowerCase(), contains('select the bus trip'));
      expect(scanRequests, 0);
    },
  );

  test(
    'ScannerStore saves history only after confirmed boarding',
    () async {
      final store = _storeWithMock(now: () => _today);
      addTearDown(store.dispose);
      final trip = Trip.fromJson(_trips().first);
      store.setStaffTrip(trip);

      final scan = await store.scanReference('SB-261201 0086');
      expect(scan.result, ScanResult.valid);
      // A valid scan alone must never create a history entry.
      expect(store.scanHistory, isEmpty);
      expect(store.boardingHistory, isEmpty);

      final error = await store.confirmBoarding(
        Booking(
          reference: 'SB-261201 0086',
          studentName: 'Amina A. Hassan',
          studentId: '24-01482',
          trip: trip,
        ),
      );

      expect(error, isNull);
      expect(store.scanHistory, hasLength(1));
      expect(store.scanHistory.single.status, 'Boarded');
      expect(store.boardingHistory, hasLength(1));
      expect(store.boardingHistory.single.reference, 'SB-261201 0086');
    },
  );

  test('ScannerStore filters legacy non-boarded history entries', () {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    final trip = Trip.fromJson(_trips().first);
    store.scanHistory = [
      ScanHistoryItem.fromScan(
        reference: 'SB-LEGACY-USED',
        passengerName: 'Used Ticket',
        studentId: '24-00001',
        trip: trip,
        timestamp: _today,
        status: 'Used',
      ),
      ScanHistoryItem.fromScan(
        reference: 'SB-LEGACY-VERIFIED',
        passengerName: 'Scanned Only',
        studentId: '24-00002',
        trip: trip,
        timestamp: _today,
        status: 'Verified',
      ),
      ScanHistoryItem.fromScan(
        reference: 'SB-BOARDED 0001',
        passengerName: 'Boarded Passenger',
        studentId: '24-00003',
        trip: trip,
        timestamp: _today,
        status: 'Boarded',
      ),
    ];

    expect(store.boardingHistory, hasLength(1));
    expect(store.boardingHistory.single.reference, 'SB-BOARDED 0001');
  });

  testWidgets('Scan History displays only confirmed boardings', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    final trip = Trip.fromJson(_trips().first);
    store.scanHistory = [
      ScanHistoryItem.fromScan(
        reference: 'SB-LEGACY-USED',
        passengerName: 'Used Ticket',
        studentId: '24-00001',
        trip: trip,
        timestamp: _today,
        status: 'Used',
      ),
      ScanHistoryItem.fromScan(
        reference: 'SB-LEGACY-VERIFIED',
        passengerName: 'Scanned Only',
        studentId: '24-00002',
        trip: trip,
        timestamp: _today,
        status: 'Verified',
      ),
      ScanHistoryItem.fromScan(
        reference: 'SB-BOARDED 0001',
        passengerName: 'Boarded Passenger',
        studentId: '24-00003',
        trip: trip,
        timestamp: _today,
        status: 'Boarded',
      ),
    ];

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: const MaterialApp(home: ScanHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('SB-BOARDED 0001'), findsOneWidget);
    expect(find.textContaining('SB-LEGACY-USED'), findsNothing);
    expect(find.textContaining('SB-LEGACY-VERIFIED'), findsNothing);
    expect(find.text('No Confirmed Boardings Yet'), findsNothing);
    // Clear History still clears hidden legacy entries too.
    expect(
      tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Clear History'),
          )
          .onPressed,
      isNotNull,
    );
  });

  test(
    'ScannerStore loadTrips requests today and keeps only today trips',
    () async {
      String? requestedDate;
      final store = _storeWithMock(
        now: () => _today,
        trips: _mixedTrips(),
        onRequest: (request) =>
            requestedDate = request.url.queryParameters['date'],
      );
      addTearDown(store.dispose);

      await store.loadTrips();

      expect(requestedDate, _todayDate);
      expect(store.trips.length, 2);
      for (final trip in store.trips) {
        expect(trip.departure.year, 2026);
        expect(trip.departure.month, 12);
        expect(trip.departure.day, 1);
      }
    },
  );

  test("ScannerStore jumps to next week's weekday trips on weekends",
      () async {
    final requestedDates = <String?>[];
    final store = _storeWithMock(
      now: () => DateTime(2026, 12, 5, 8, 0), // Saturday
      tripsForDate: (date) {
        if (date != '2026-12-07' && date != '2026-12-09') return [];
        final idDate = date!.replaceAll('-', '');
        return [
          _tripJson(
            id: '$idDate-M1-0800',
            from: _sg,
            to: _ils,
            departure: '${date}T08:00:00',
            label: 'M1',
            shift: 'morning',
            time: '08:00',
          ),
        ];
      },
      onRequest: (request) =>
          requestedDates.add(request.url.queryParameters['date']),
    );
    addTearDown(store.dispose);

    await store.loadTrips();

    // The weekend loader asks for Monday-Friday of the upcoming week.
    expect(requestedDates, [
      '2026-12-07',
      '2026-12-08',
      '2026-12-09',
      '2026-12-10',
      '2026-12-11',
    ]);
    expect(store.hasTripsToday, isFalse);
    expect(store.isShowingUpcoming, isTrue);
    expect(store.isShowingNextWeek, isTrue);
    expect(store.upcomingDate, DateTime(2026, 12, 7, 8, 0));
    expect(store.upcomingEndDate, DateTime(2026, 12, 9, 8, 0));
    expect(store.trips.map((t) => t.id), [
      '20261207-M1-0800',
      '20261209-M1-0800',
    ]);
  });

  test('ScannerStore stays empty when next week has no weekday trips',
      () async {
    final store = _storeWithMock(
      now: () => DateTime(2026, 12, 5, 8, 0), // Saturday
      tripsForDate: (_) => [],
    );
    addTearDown(store.dispose);

    await store.loadTrips();

    expect(store.trips, isEmpty);
    expect(store.isShowingUpcoming, isFalse);
    expect(store.isShowingNextWeek, isFalse);
    expect(store.upcomingDate, isNull);
    expect(store.upcomingEndDate, isNull);
  });

  testWidgets('app boots through the loading screen into trip selection', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);

    await tester.pumpWidget(SchoolBusScannerApp(store: store));
    await tester.pump();

    expect(find.byType(BusLoadingScreen), findsOneWidget);
    expect(find.text('Select Trip for Boarding'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.text('Select Trip for Boarding'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsOneWidget);
    expect(find.text('A1 · Afternoon'), findsOneWidget);
  });

  testWidgets('BusLoadingScreen renders scanner branding without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: BusLoadingScreen(
          title: 'School Bus Scanner',
          subtitle: 'Boarding validation, ready when you are.',
          message: 'Loading trips for boarding…',
          badge: 'BUS STAFF',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('School Bus Scanner'), findsOneWidget);
    expect(find.text('BUS STAFF'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Replacing the screen must dispose the AnimationController cleanly.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('back arrow from scanner returns to trip selection', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    await store.loadTrips();

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: const MaterialApp(home: SelectTripScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Pick a trip and open the scanner.
    await tester.tap(find.text('M1 · Morning'));
    await tester.pump();
    await tester.tap(find.text('Open Scanner'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Scan E-Ticket'), findsOneWidget);
    expect(find.byTooltip('Back to trip selection'), findsOneWidget);

    // Tapping the top-left back arrow must pop back to trip selection.
    await tester.tap(find.byTooltip('Back to trip selection'));
    await tester.pumpAndSettle();

    expect(find.text('Scan E-Ticket'), findsNothing);
    expect(find.text('Select Trip for Boarding'), findsOneWidget);
  });

  testWidgets('today trips are grouped into morning and afternoon sections', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today, trips: _mixedTrips());
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('Select Trip for Boarding'), findsOneWidget);
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Afternoon'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsOneWidget);
    expect(find.text('A1 · Afternoon'), findsOneWidget);
    // Trips from future dates are filtered out.
    expect(find.text('A2 · Afternoon'), findsNothing);
    expect(find.text('No trips scheduled for today'), findsNothing);

    // Morning section must render before the afternoon section.
    final morningTop = tester.getTopLeft(find.text('Morning')).dy;
    final afternoonTop = tester.getTopLeft(find.text('Afternoon')).dy;
    final morningCardTop = tester.getTopLeft(find.text('M1 · Morning')).dy;
    final afternoonCardTop = tester.getTopLeft(find.text('A1 · Afternoon')).dy;
    expect(morningTop, lessThan(afternoonTop));
    expect(morningCardTop, lessThan(afternoonCardTop));
  });

  testWidgets('trip selection allows full trips and cross-shift switching', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(
      now: () => _today,
      trips: [
        _tripJson(
          id: '20261201-M1-0800',
          from: _sg,
          to: _ils,
          departure: '2026-12-01T08:00:00',
          label: 'M1',
          shift: 'morning',
          time: '08:00',
          booked: 30,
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
      ],
    );
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('M1 · Morning'), findsOneWidget);
    expect(find.text('A1 · Afternoon'), findsOneWidget);

    // The scanner can be opened at any time; with trips available but none
    // selected, tapping it shows the "Please select a trip first." dialog.
    expect(
      tester
          .widget<ClayButton>(
            find.widgetWithText(ClayButton, 'Open Scanner'),
          )
          .onPressed,
      isNotNull,
    );

    // A fully booked trip is still selectable.
    await tester.tap(find.text('M1 · Morning'));
    await tester.pump();
    expect(
      tester
          .widget<ClayButton>(
            find.widgetWithText(ClayButton, 'Open Scanner'),
          )
          .onPressed,
      isNotNull,
    );

    // Selecting an afternoon trip deselects the morning trip.
    await tester.ensureVisible(find.text('A1 · Afternoon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A1 · Afternoon'));
    await tester.pump();
    expect(
      tester
          .widget<RadioGroup<Trip>>(find.byType(RadioGroup<Trip>))
          .groupValue
          ?.id,
      '20261201-A1-1330',
    );
  });

  testWidgets('shows empty state when no trips are scheduled for today', (
    WidgetTester tester,
  ) async {
    // Thursday: trips exist in the mock, but none of them are for today.
    final store = _storeWithMock(
      now: () => DateTime(2026, 12, 3, 8, 0),
      trips: _trips(),
    );
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('Select Trip for Boarding'), findsOneWidget);
    expect(find.text('No trips scheduled for today'), findsOneWidget);
    expect(find.text('Open Scanner'), findsOneWidget);

    // The button must be enabled even with no selectable trip.
    expect(
      tester
          .widget<ClayButton>(
            find.widgetWithText(ClayButton, 'Open Scanner'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('shows empty state on weekends without a weekend restriction', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => DateTime(2026, 12, 5, 8, 0));
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('Select Trip for Boarding'), findsOneWidget);
    expect(find.text('No upcoming weekday trips scheduled'), findsOneWidget);
    expect(find.text('No trips scheduled for today'), findsNothing);
    expect(
      find.text('Please check back later or contact the dispatch team.'),
      findsOneWidget,
    );
    expect(
      find.text('The campus bus does not run on Saturdays or Sundays.'),
      findsNothing,
    );
    expect(find.byType(OfflineNoticeCard), findsNothing);

    // Open Scanner is enabled on weekends and opens the scanner with no trip.
    final button = tester.widget<ClayButton>(
      find.widgetWithText(ClayButton, 'Open Scanner'),
    );
    expect(button.onPressed, isNotNull);

    await tester.tap(find.text('Open Scanner'));
    await tester.pumpAndSettle();

    expect(find.text('Scan E-Ticket'), findsOneWidget);
    expect(find.textContaining('general mode'), findsOneWidget);
    expect(store.staffTrip, isNull);
  });

  testWidgets('shows offline notice card while loading trips fails offline', (
    WidgetTester tester,
  ) async {
    final store = ScannerStore(
      apiClient: ApiClient(
        client: MockClient(
          (request) async => throw http.ClientException('connection refused'),
        ),
        baseUrl: 'http://test',
      ),
      now: () => _today,
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: const MaterialApp(home: SelectTripScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OfflineNoticeCard), findsOneWidget);
    expect(find.text('No trips scheduled for today'), findsNothing);
  });

  testWidgets('long route labels do not cause RenderFlex overflow', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _pumpSelectTripScreen(tester, store);

    // Long route labels ('MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam') must
    // wrap instead of overflowing.
    expect(tester.takeException(), isNull);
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

  test('ScannerStore refuses to confirm a ticket for another trip', () async {
    final selectedTrip = Trip.fromJson(
      _tripJson(
        id: '20261201-M1-0800',
        from: _sg,
        to: _ils,
        departure: '2026-12-01T08:00:00',
        label: 'M1',
        shift: 'morning',
        time: '08:00',
      ),
    );
    final ticketTrip = Trip.fromJson(
      _tripJson(
        id: '20261201-A1-1330',
        from: _sg,
        to: _ils,
        departure: '2026-12-01T13:30:00',
        label: 'A1',
        shift: 'afternoon',
        time: '13:30',
      ),
    );
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    store.setStaffTrip(selectedTrip);

    final error = await store.confirmBoarding(
      Booking(
        reference: 'SB-261201 0086',
        studentName: 'Amina A. Hassan',
        studentId: '24-01482',
        trip: ticketTrip,
      ),
    );

    expect(error, isNotNull);
    expect(error!.toLowerCase(), contains('different bus trip'));
  });

  test('ScannerStore blocks scans and boarding on an ended trip', () async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);

    final ended = Trip.fromJson(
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
    store.setStaffTrip(ended);

    final scan = await store.scanReference('SB-261201 0086');
    expect(scan.result, ScanResult.expired);
    expect(scan.message.toLowerCase(), contains('ended'));

    final booking = Booking(
      reference: 'SB-261201 0086',
      studentName: 'Amina A. Hassan',
      studentId: '24-01482',
      trip: ended,
    );
    final error = await store.confirmBoarding(booking);
    expect(error, isNotNull);
    expect(error!.toLowerCase(), contains('ended'));
  });

  testWidgets('scanner home shows Trip Ended and blocks manual entry', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);

    final ended = Trip.fromJson(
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
    store.setStaffTrip(ended);

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: const MaterialApp(home: ScannerHomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Trip Ended'), findsWidgets);
    expect(find.textContaining('already ended'), findsWidgets);

    await tester.tap(find.text('Enter Reference Manually'));
    await tester.pump();

    // The manual-entry sheet must not open for an ended trip.
    expect(
      find.text('Type the booking reference shown on the student\'s e-ticket.'),
      findsNothing,
    );
  });

  testWidgets('trip selection shows Trip Ended and Scheduled badges', (
    WidgetTester tester,
  ) async {
    final store = _storeWithMock(
      now: () => _today,
      trips: [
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
        _tripJson(
          id: '20261201-A1-1330',
          from: _sg,
          to: _ils,
          departure: '2026-12-01T13:30:00',
          label: 'A1',
          shift: 'afternoon',
          time: '13:30',
        ),
      ],
    );
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('Ended'), findsOneWidget);
    expect(find.text('Scheduled'), findsOneWidget);
  });

  testWidgets(
    'weekend shows next week weekday trips and requires a selection',
    (WidgetTester tester) async {
    final store = _storeWithMock(
      now: () => DateTime(2026, 12, 5, 8, 0), // Saturday
      tripsForDate: (date) => date == '2026-12-07'
          ? [
              _tripJson(
                id: '20261207-M1-0800',
                from: _sg,
                to: _ils,
                departure: '2026-12-07T08:00:00',
                label: 'M1',
                shift: 'morning',
                time: '08:00',
              ),
            ]
          : [],
    );
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('No trips today (weekend)'), findsNothing);
    expect(
      find.text("No trips today — showing next week's weekday trips"),
      findsOneWidget,
    );
    expect(find.textContaining('Upcoming weekday trips:'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsOneWidget);
    expect(find.text('Mon, Dec 7, 2026'), findsOneWidget);

    // With trips available, opening the scanner without a selection shows the
    // existing "Please select a trip first." Clay dialog.
    await tester.tap(find.text('Open Scanner'));
    await tester.pumpAndSettle();
    expect(find.text('No Trip Selected'), findsOneWidget);
    expect(find.text('Please select a trip first.'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('M1 · Morning'));
    await tester.pump();

    final button = tester.widget<ClayButton>(
      find.widgetWithText(ClayButton, 'Open Scanner'),
    );
    expect(button.onPressed, isNotNull);

    await tester.tap(find.text('Open Scanner'));
    await tester.pumpAndSettle();

    expect(find.text('Scan E-Ticket'), findsOneWidget);
    expect(find.text('Trip matching enforced'), findsOneWidget);
    expect(find.textContaining('Next week:'), findsOneWidget);
    expect(store.staffTrip?.id, '20261207-M1-0800');
  });

  testWidgets('scan result confirms a matching trip and allows boarding', (
    WidgetTester tester,
  ) async {
    final tripJson = _tripJson(
      id: '20261201-M1-0800',
      from: _sg,
      to: _ils,
      departure: '2026-12-01T08:00:00',
      label: 'M1',
      shift: 'morning',
      time: '08:00',
    );
    final trip = Trip.fromJson(tripJson);
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    store.setStaffTrip(trip);

    final scanOut = ScanOut(
      result: ScanResult.valid,
      message: 'Valid ticket. Proceed to confirm boarding.',
      booking: BookingOut.fromJson({
        'id': 1,
        'reference': 'SB-261201 0086',
        'tripId': trip.id,
        'studentName': 'Amina A. Hassan',
        'studentId': '24-01482',
        'status': 'confirmed',
        'createdAt': '2026-12-01T07:00:00',
      }),
      trip: trip,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: MaterialApp(home: ScanResultScreen(scanOut: scanOut)),
      ),
    );
    await tester.pump();

    expect(find.text('TRIP MATCH CONFIRMED'), findsOneWidget);
    expect(find.text('Amina A. Hassan'), findsOneWidget);
    expect(find.text('24-01482'), findsOneWidget);
    expect(find.text('Trip matches your selection'), findsOneWidget);
    expect(find.text('Confirm Boarding'), findsOneWidget);
  });

  testWidgets(
    'confirmed boarding replaces invalid result with success header',
    (WidgetTester tester) async {
      final tripJson = _tripJson(
        id: '20261201-M1-0800',
        from: _sg,
        to: _ils,
        departure: '2026-12-01T08:00:00',
        label: 'M1',
        shift: 'morning',
        time: '08:00',
      );
      final trip = Trip.fromJson(tripJson);
      final store = _storeWithMock(now: () => _today);
      addTearDown(store.dispose);
      store.setStaffTrip(trip);

      final scanOut = ScanOut(
        result: ScanResult.valid,
        message: 'Valid ticket. Proceed to confirm boarding.',
        booking: BookingOut.fromJson({
          'id': 1,
          'reference': 'SB-261201 0086',
          'tripId': trip.id,
          'studentName': 'Amina A. Hassan',
          'studentId': '24-01482',
          'status': 'confirmed',
          'createdAt': '2026-12-01T07:00:00',
        }),
        trip: trip,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ScannerStore>.value(
          value: store,
          child: MaterialApp(home: ScanResultScreen(scanOut: scanOut)),
        ),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('Confirm Boarding'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Boarding'));
      await tester.pumpAndSettle();

      expect(find.text('TICKET CONFIRMED SUCCESSFULLY'), findsOneWidget);
      expect(find.text('INVALID TICKET'), findsNothing);
      expect(find.text('Boarding Confirmed Successfully!'), findsNothing);
      expect(find.text('Confirm Boarding'), findsNothing);
      expect(find.text('Scan Next Ticket'), findsOneWidget);
      expect(find.text('USED'), findsOneWidget);
    },
  );

  testWidgets('a previously used ticket still shows INVALID TICKET', (
    WidgetTester tester,
  ) async {
    final tripJson = _tripJson(
      id: '20261201-M1-0800',
      from: _sg,
      to: _ils,
      departure: '2026-12-01T08:00:00',
      label: 'M1',
      shift: 'morning',
      time: '08:00',
    );
    final trip = Trip.fromJson(tripJson);
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    store.setStaffTrip(trip);

    final scanOut = ScanOut(
      result: ScanResult.alreadyUsed,
      message: 'This ticket has already been used and scanned previously.',
      booking: BookingOut.fromJson({
        'id': 1,
        'reference': 'SB-261201 0086',
        'tripId': trip.id,
        'studentName': 'Amina A. Hassan',
        'studentId': '24-01482',
        'status': 'used',
        'createdAt': '2026-12-01T07:00:00',
      }),
      trip: trip,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: MaterialApp(home: ScanResultScreen(scanOut: scanOut)),
      ),
    );
    await tester.pump();

    expect(find.text('INVALID TICKET'), findsOneWidget);
    expect(
      find.text('This ticket has already been used and scanned previously.'),
      findsOneWidget,
    );
    expect(find.text('TICKET CONFIRMED SUCCESSFULLY'), findsNothing);
    expect(find.text('Boarding Confirmed Successfully!'), findsNothing);
    expect(find.text('Scan Next Ticket'), findsOneWidget);
  });

  testWidgets('scan result clearly rejects a ticket from another trip', (
    WidgetTester tester,
  ) async {
    final selectedTrip = Trip.fromJson(
      _tripJson(
        id: '20261201-A1-1330',
        from: _sg,
        to: _ils,
        departure: '2026-12-01T13:30:00',
        label: 'A1',
        shift: 'afternoon',
        time: '13:30',
      ),
    );
    final ticketTrip = Trip.fromJson(
      _tripJson(
        id: '20261201-M1-0800',
        from: _sg,
        to: _ils,
        departure: '2026-12-01T08:00:00',
        label: 'M1',
        shift: 'morning',
        time: '08:00',
      ),
    );
    final store = _storeWithMock(now: () => _today);
    addTearDown(store.dispose);
    store.setStaffTrip(selectedTrip);

    final scanOut = ScanOut(
      result: ScanResult.valid,
      message: 'Valid ticket.',
      booking: BookingOut.fromJson({
        'id': 1,
        'reference': 'SB-261201 0086',
        'tripId': ticketTrip.id,
        'studentName': 'Amina A. Hassan',
        'studentId': '24-01482',
        'status': 'confirmed',
        'createdAt': '2026-12-01T07:00:00',
      }),
      trip: ticketTrip,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ScannerStore>.value(
        value: store,
        child: MaterialApp(home: ScanResultScreen(scanOut: scanOut)),
      ),
    );
    await tester.pump();

    expect(find.text('WRONG TRIP'), findsOneWidget);
    expect(find.text('TICKET BELONGS TO'), findsOneWidget);
    expect(find.text('YOU SELECTED'), findsOneWidget);
    expect(find.text('M1 · Morning'), findsOneWidget);
    expect(find.text('A1 · Afternoon'), findsOneWidget);
    expect(find.text('Amina A. Hassan'), findsOneWidget);
    expect(find.text('Confirm Boarding'), findsNothing);
    expect(find.text('Scan Next Ticket'), findsOneWidget);
  });
}
