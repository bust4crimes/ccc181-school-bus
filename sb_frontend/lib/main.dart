import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/booking_store.dart';
import 'screens/student_main_scaffold.dart';
import 'theme/clay_theme.dart';
import 'widgets/bus_loading_screen.dart';
import 'widgets/startup_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = BookingStore();
  runApp(
    ChangeNotifierProvider.value(value: store, child: const SchoolBusApp()),
  );
}

class SchoolBusApp extends StatelessWidget {
  const SchoolBusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context, listen: false);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'School Bus',
      theme: buildClayTheme(),
      home: StartupGate(
        // Restore the saved student session while the animated splash is on
        // screen so the Home page never flashes a logged-out state.
        initialize: () {
          if (store.sessionRestored) return Future<void>.value();
          return store.restoreSession();
        },
        // Keep the original first-launch copy; in-app loaders use "Loading...".
        splash: const BusLoadingScreen(message: 'Preparing your trips…'),
        child: const StudentMainScaffold(),
      ),
    );
  }
}
