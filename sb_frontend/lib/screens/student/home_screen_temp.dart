import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import 'available_trips_screen.dart';
import '../../widgets/route_card.dart';
import '../../widgets/login_gate.dart';
import '../../widgets/bus_loading_overlay.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_widgets.dart';
import 'booking_flow.dart';

class StudentHomeScreen extends StatelessWidget {
  final VoidCallback onNavigateToBooking;
  final VoidCallback onNavigateToTicket;

  const StudentHomeScreen({
    super.key,
    required this.onNavigateToBooking,
    required this.onNavigateToTicket,
  });

  /// Resolves the [BookingStore] from the provider, falling back to a local
  /// store when the home screen is rendered standalone (previews/tests).
  BookingStore _resolveStore(BuildContext context) {
    try {
      return Provider.of<BookingStore>(context);
    } on ProviderNotFoundException {
      return BookingStore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _resolveStore(context);
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        const Positioned(
          top: -90,
          right: -70,
          child: _PastelCircle(size: 230, color: Color(0x66F8D6E4)),
        ),
        const Positioned(
          top: 330,
          left: -100,
          child: _PastelCircle(size: 220, color: Color(0x55FCF7F9)),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your campus.\nYour ride.', style: ClayText.heading),
              const SizedBox(height: 10),
              const Text(
                'Book your school bus trip easily and secure your spot.',
                style: ClayText.subtitle,
              ),
              const SizedBox(height: 24),

              _StudentAccountCard(store: store),

              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ClayButton(
                      onPressed: () async {
                        await openBookingFlow(context);
                      },
                      variant: ClayButtonVariant.primary,
                      height: 56,
                      child: const Text('Book a Trip'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClayButton(
                      key: const Key('browse-trips-button'),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AvailableTripsScreen(),
                          ),
                        );
                      },
                      variant: ClayButtonVariant.outline,
                      height: 48,
                      child: const Text('Browse Trip Schedules'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Two campuses. Fixed routes.',
                style: ClayText.headingMedium,
              ),
              const SizedBox(height: 15),
              const RouteCard(
                routeNumber: '01',
                departure: 'MSU-TCTO Sanga-Sanga',
                destination: 'MSU-ILS Tubig Mampallam',
              ),
              const SizedBox(height: 15),
              const RouteCard(
                routeNumber: '02',
                departure: 'MSU-ILS Tubig Mampallam',
                destination: 'MSU-TCTO Sanga-Sanga',
              ),

              const SizedBox(height: 25),
              // Steps container
              const ClayCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How it works',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: ClayColors.text,
                      ),
                    ),
                    SizedBox(height: 12),
                    _StepRow(
                      number: '1',
                      title: 'Book your trip',
                      desc: 'Choose departure and reserve 1 spot.',
                    ),
                    SizedBox(height: 8),
                    _StepRow(
                      number: '2',
                      title: 'Get E-Ticket',
                      desc: 'Instant QR code generated for your ride.',
                    ),
                    SizedBox(height: 8),
                    _StepRow(
                      number: '3',
                      title: 'Show QR',
                      desc: 'Present QR to bus staff upon boarding.',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ],
    );
  }
}

/// Large flat pastel circle used as a soft background accent.
class _PastelCircle extends StatelessWidget {
  const _PastelCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String number;
  final String title;
  final String desc;

  const _StepRow({
    required this.number,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: ClayColors.primary,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: ClayColors.text,
                ),
              ),
              Text(
                desc,
                style: TextStyle(color: ClayColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StudentAccountCard extends StatelessWidget {
  final BookingStore store;

  const _StudentAccountCard({required this.store});
  Future<void> _openLogin(BuildContext context) async {
    await openStudentLogin(context);
  }

  Future<void> _switchStudent(BuildContext context) async {
    await showBusLoadingTransition(context);
    if (!context.mounted) return;
    await openStudentLogin(
      context,
      initialFirstName: store.studentFirstName,
      initialLastName: store.studentLastName,
      initialId: store.studentId,
      message: 'Enter the new student details to switch accounts.',
    );
  }

  Future<void> _logOut(BuildContext context) async {
    await runWithBusLoading<void>(context, action: store.signOut);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logged out.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = store.isLoggedIn;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (loggedIn) ...[
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: ClayColors.ok,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Signed in as',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ClayColors.text,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              store.studentName ?? '',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: ClayColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'ID Number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: ClayColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              store.studentId ?? '',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: ClayColors.text,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      await _switchStudent(context);
                    },
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Switch Student Account'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      await _logOut(context);
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Log Out'),
                  ),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  color: ClayColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Log in to book your trip',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: ClayColors.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter your First Name, Last Name, and ID Number to reserve '
              'a spot.',
              style: TextStyle(
                color: ClayColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ClayButton(
                onPressed: () async {
                  await _openLogin(context);
                },
                variant: ClayButtonVariant.primary,
                height: 54,
                child: const Text('Log In'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
