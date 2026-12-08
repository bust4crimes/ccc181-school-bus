import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/booking_store.dart';
import '../theme/app_theme.dart';
import '../widgets/login_gate.dart';
import '../widgets/bus_loading_overlay.dart';
import 'student/booking_history_screen.dart';
import 'student/home_screen.dart';
import 'student/my_booking_screen.dart';
import 'student/my_eticket_screen.dart';

class StudentMainScaffold extends StatefulWidget {
  final int initialTab;

  /// Optional booking reference to focus when opening the E-Ticket tab.
  final String? initialETicketReference;

  const StudentMainScaffold({
    super.key,
    this.initialTab = 0,
    this.initialETicketReference,
  });

  static void jumpToTab(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<_StudentMainScaffoldState>();
    state?.setTab(index);
  }

  @override
  State<StudentMainScaffold> createState() => _StudentMainScaffoldState();
}

class _StudentMainScaffoldState extends State<StudentMainScaffold> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  void setTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  /// Home is always browsable. My Booking and My E-Ticket are student-specific,
  /// so an unauthenticated tap prompts for login and then continues to the
  /// requested destination.
  Future<void> _selectTab(int index) async {
    if (index == _currentIndex) return;
    if (index == 0) {
      setState(() => _currentIndex = 0);
      return;
    }

    final store = Provider.of<BookingStore>(context, listen: false);
    if (!store.sessionRestored) {
      await store.restoreSession();
      if (!mounted) return;
    }

    if (!store.isLoggedIn) {
      final message = index == 1
          ? 'Please log in first to view your booking.'
          : 'Please log in first to view your e-ticket.';
      final loggedIn = await ensureStudentLoggedIn(context, message: message);
      if (!loggedIn || !mounted) return;
    }

    await runWithBusLoading<void>(
      context,
      action: () async {
        if (!mounted) return;
        setState(() => _currentIndex = index);
      },
    );
  }

  Future<void> _openHistory() async {
    final store = Provider.of<BookingStore>(context, listen: false);
    await runWithBusLoading<void>(context, action: store.ensureHistoryLoaded);
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const BookingHistoryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      StudentHomeScreen(
        onNavigateToBooking: () => _selectTab(1),
        onNavigateToTicket: () => _selectTab(2),
      ),
      const MyBookingScreen(),
      MyETicketScreen(initialBookingReference: widget.initialETicketReference),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.directions_bus, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text(
              'School Bus',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
          ],
        ),
        actions: [
          if (_currentIndex == 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton(
                onPressed: _openHistory,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  'History',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'STUDENT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _selectTab,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.muted,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_outline),
            activeIcon: Icon(Icons.bookmark),
            label: 'My Booking',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_outlined),
            activeIcon: Icon(Icons.qr_code),
            label: 'E-Ticket',
          ),
        ],
      ),
    );
  }
}
