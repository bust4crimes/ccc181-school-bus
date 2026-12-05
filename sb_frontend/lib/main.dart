import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'data/booking_store.dart';
import 'screens/student_main_scaffold.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = BookingStore();
  await store.initialize();
  runApp(
    ChangeNotifierProvider.value(
      value: store,
      child: const SchoolBusApp(),
    ),
  );
}

class SchoolBusApp extends StatelessWidget {
  const SchoolBusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'School Bus',
      theme: buildTheme(),
      home: const StudentMainScaffold(),
    );
  }
}
