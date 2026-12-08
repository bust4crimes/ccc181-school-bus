import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/trip.dart';
import '../../data/booking_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/offline_notice_card.dart';
import '../../widgets/trip_header.dart';
import '../../widgets/login_gate.dart';
import '../../widgets/bus_loading_overlay.dart';
import 'booking_confirmation_screen.dart';

class PassengerInfoScreen extends StatefulWidget {
  final Trip trip;

  const PassengerInfoScreen({super.key, required this.trip});

  @override
  State<PassengerInfoScreen> createState() => _PassengerInfoScreenState();
}

class _PassengerInfoScreenState extends State<PassengerInfoScreen> {
  late final TextEditingController nameController;
  late final TextEditingController idController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    idController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Always pre-fill from the currently logged-in student session so the
    // passenger details follow the active account and never use fallback
    // values.
    final store = Provider.of<BookingStore>(context);
    nameController.text = store.studentName ?? '';
    idController.text = store.studentId ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    idController.dispose();
    super.dispose();
  }

  Future<void> _confirmBooking(BookingStore store) async {
    final error = await store.bookForCurrentStudent(widget.trip);
    if (error != null) {
      if (mounted && !store.offlineError) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const BookingConfirmationScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Passenger Information')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'One trip. One reserved spot.',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [TripHeader(trip: widget.trip)],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Student Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('passenger_info_name'),
              controller: nameController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Student Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('passenger_info_id'),
              controller: idController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Student ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'These details come from your logged-in student account. Please double-check before confirming.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (store.errorMessage != null) ...[
              const SizedBox(height: 12),
              if (store.offlineError)
                OfflineNoticeCard(
                  margin: EdgeInsets.zero,
                  onRetry: store.isLoading
                      ? null
                      : () => _confirmBooking(store),
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.badTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.bad),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.bad,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          store.errorMessage!,
                          style: const TextStyle(
                            color: AppColors.bad,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await showBusLoadingTransition(context);
                  if (!context.mounted) return;
                  final updated = await openStudentLogin(
                    context,
                    initialFirstName: store.studentFirstName,
                    initialLastName: store.studentLastName,
                    initialId: store.studentId,
                    message:
                        'Enter the new student details to switch accounts.',
                  );
                  if (!context.mounted) {
                    return;
                  }
                  if (updated) {
                    final fresh = Provider.of<BookingStore>(
                      context,
                      listen: false,
                    );
                    nameController.text = fresh.studentName ?? '';
                    idController.text = fresh.studentId ?? '';
                  }
                },
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Switch Student Account'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: store.isLoading
                    ? null
                    : () => _confirmBooking(store),
                child: store.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Confirm Booking'),
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                "You're reserving a spot, not a specific physical seat.",
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
