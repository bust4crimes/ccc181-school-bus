import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/scanner_store.dart';
import 'screens/select_trip_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/bus_loading_screen.dart';
import 'widgets/startup_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SchoolBusScannerApp());
}

/// Dedicated passwordless staff scanner app. Opens directly into the scanner
/// flow (trip selection → QR scanning → boarding confirmation) with no
/// password or login screen.
class SchoolBusScannerApp extends StatefulWidget {
  const SchoolBusScannerApp({super.key, this.store});

  /// Optional store injection used by tests. When omitted the app owns and
  /// disposes its own [ScannerStore].
  final ScannerStore? store;

  @override
  State<SchoolBusScannerApp> createState() => _SchoolBusScannerAppState();
}

class _SchoolBusScannerAppState extends State<SchoolBusScannerApp> {
  late final ScannerStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? ScannerStore();
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ScannerStore>.value(
      value: _store,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'School Bus Scanner',
        theme: buildTheme(),
        home: StartupGate(
          // Load today's (or the next available weekday's) trips behind the
          // animated splash so trip selection appears already populated.
          initialize: _store.loadTrips,
          splash: const BusLoadingScreen(
            title: 'School Bus Scanner',
            subtitle: 'Boarding validation, ready when you are.',
            message: 'Loading trips for boarding…',
            badge: 'BUS STAFF',
          ),
          child: const SelectTripScreen(),
        ),
      ),
    );
  }
}
