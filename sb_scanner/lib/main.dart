import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/scanner_store.dart';
import 'screens/select_trip_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const SchoolBusScannerApp());
}

/// Dedicated passwordless staff scanner app. Opens directly into the scanner
/// flow (trip selection → QR scanning → boarding confirmation) with no
/// password or login screen.
class SchoolBusScannerApp extends StatelessWidget {
  const SchoolBusScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ScannerStore>(
      create: (_) => ScannerStore()..loadTrips(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'School Bus Scanner',
        theme: buildTheme(),
        home: const SelectTripScreen(),
      ),
    );
  }
}
