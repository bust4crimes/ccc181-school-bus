import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'student/home_screen.dart';
import 'student/my_booking_screen.dart';
import 'student/my_eticket_screen.dart';

class StudentMainScaffold extends StatefulWidget {
  final int initialTab;

  const StudentMainScaffold({super.key, this.initialTab = 0});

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

  @override
  Widget build(BuildContext context) {
    final screens = [
      StudentHomeScreen(
        onNavigateToBooking: () => setState(() => _currentIndex = 1),
        onNavigateToTicket: () => setState(() => _currentIndex = 2),
      ),
      MyBookingScreen(
        onNavigateToTicket: () => setState(() => _currentIndex = 2),
      ),
      const MyETicketScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.directions_bus, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text(
              'School Bus',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text),
            ),
          ],
        ),
        actions: [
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
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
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
