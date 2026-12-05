import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sb_scanner/data/scanner_store.dart';
import 'package:sb_scanner/main.dart';
import 'package:sb_scanner/screens/scanner_home_screen.dart';
import 'package:sb_scanner/screens/select_trip_screen.dart';
import 'package:sb_scanner/models/booking.dart';
import 'package:sb_scanner/models/scan_result.dart';
import 'package:sb_scanner/models/trip.dart';
import 'package:sb_scanner/services/api_client.dart';
import 'package:sb_scanner/widgets/offline_notice_card.dart';

const String _sg = 'MSU-TCTO Sanga-Sanga';
const String _ils = 'MSU-ILS Tubig Mampallam';

/// Fixed "today" so tests never depend on the real calendar. 2026-12-01 is a
/// Tuesday, and 2026-12-05 is the following Saturday (no bus service).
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

/// Today's trips plus one trip from a future weekday, used to prove the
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
}) => MockClient((request) async {
  onRequest?.call(request);
  if (request.url.path == '/trips') {
    return http.Response(jsonEncode(trips ?? _trips()), 200);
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
  return http.Response('Not Found', 404);
});

ScannerStore _storeWithMock({
  DateTime Function()? now,
  List<Map<String, dynamic>>? trips,
  void Function(http.Request)? onRequest,
}) => ScannerStore(
  apiClient: ApiClient(
    client: _mockClient(onRequest: onRequest, trips: trips),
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

  test('ScannerStore loadTrips shows empty schedule on weekends', () async {
    var called = false;
    final store = ScannerStore(
      apiClient: ApiClient(
        client: MockClient((request) async {
          called = true;
          return http.Response('[]', 200);
        }),
        baseUrl: 'http://test',
      ),
      now: () => DateTime(2026, 12, 5, 8, 0),
    );
    addTearDown(store.dispose);

    await store.loadTrips();

    expect(called, isFalse);
    expect(store.trips, isEmpty);
    expect(store.isWeekendToday, isTrue);
  });

  testWidgets('app widget boots (SchoolBusScannerApp)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SchoolBusScannerApp());
    await tester.pump();
    expect(find.text('Select Trip for Boarding'), findsOneWidget);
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

    // A fully booked trip is still selectable.
    await tester.tap(find.text('M1 · Morning'));
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Open Scanner'),
          )
          .onPressed,
      isNotNull,
    );

    // Selecting an afternoon trip deselects the morning trip.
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
  });

  testWidgets('shows empty state on weekends', (WidgetTester tester) async {
    final store = _storeWithMock(now: () => DateTime(2026, 12, 5, 8, 0));
    addTearDown(store.dispose);

    await _pumpSelectTripScreen(tester, store);

    expect(find.text('Select Trip for Boarding'), findsOneWidget);
    expect(find.text('No trips scheduled for today'), findsOneWidget);
    expect(find.byType(OfflineNoticeCard), findsNothing);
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
    final futureJson = _tripJson(
      id: '20300102-M1-0800',
      from: _sg,
      to: _ils,
      departure: '2030-01-02T08:00:00',
      label: 'M1',
      shift: 'morning',
      time: '08:00',
    )..remove('hasStarted')
     ..remove('hasEnded');
    final future = Trip.fromJson(futureJson);
    expect(future.hasStarted, isFalse);
    expect(future.hasEnded, isFalse);
    expect(future.endDt, DateTime(2030, 1, 2, 8, 30));

    final pastJson = _tripJson(
      id: '20200102-M1-0800',
      from: _sg,
      to: _ils,
      departure: '2020-01-02T08:00:00',
      label: 'M1',
      shift: 'morning',
      time: '08:00',
    )..remove('hasStarted')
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
      find.text(
        'Type the booking reference shown on the student\'s e-ticket.',
      ),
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

    expect(find.text('Trip Ended'), findsOneWidget);
    expect(find.text('Scheduled'), findsOneWidget);
  });
}
