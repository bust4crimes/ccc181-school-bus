# Prompt for the VS Code model: School Bus App (Flutter frontend prototype)

## Role and goal
You are a senior Flutter developer. Inside my existing project `sb_frontend` (Flutter, Material 3), build a **fully clickable prototype with mock data (no backend yet)** that matches my Figma design: a **magenta/pink theme**, a Student side and a Bus Staff side. Reuse and refactor my existing files in `lib/` (home, available trips, passenger info, booking confirmation, booking success, `TripCard`, `RouteCard`, `Booking`, `BookingService`). Do not touch `android/`, `ios/`, `web/` or other platform folders.

## Business rules (do not break these)
1. Two campuses, fixed routes: MSU-TCTO Sanga-Sanga and MSU-ILS Tubig Mampallam, alternating directions.
2. **Capacity is 30 booking spots per trip.** Each trip counts its own bookings. At 30/30 show "Fully Booked" and disable booking.
3. No seat numbers. A booking reserves one spot only.
4. Booking statuses: `confirmed`, `cancelled`, `used`.
5. Cancel is allowed only before the trip departs. Cancelling sets `cancelled`, voids the QR and frees one spot (booked count minus 1).
6. Staff scan outcomes (one reason at a time): valid, booking not found, booking cancelled, wrong trip, ticket already used, ticket expired. A valid scan still needs the **Confirm Boarding** button, which sets `used`. A used ticket can never be accepted twice.
7. Students never scan their own ticket; the e-ticket screen says so.

## Design tokens (from Figma)
- Primary magenta `#C2187E`, pressed `#9E1166`, page background `#FDF1F7`, card white, border `#F2D5E5`, text `#2A1824`, muted `#7C6371`, success `#1E8E5A`, error `#D6336C`, error tint `#FDE3EC`.
- Cards: 14 to 16 radius, 1px border, no heavy shadows. Buttons: full width, 12 radius, 52 height, bold label. Tags are small pills ("AVAILABLE", "FULLY BOOKED", "CONFIRMED", "CANCELLED", "VALID").
- Bottom navigation (Student): Home, My Booking, E-Ticket. Top bar: bus logo + "School Bus" + role label (STUDENT / BUS STAFF) on the right.
- Replace the old blue `#2457A7` and `#17345F` everywhere.

## Screens to build (copy text exactly as written)
**Student**
1. Home: "Your campus. Your ride." / "Book your school bus trip easily and secure your spot." Buttons: Book a Trip, My Booking, My E-Ticket. Section "Two campuses. Fixed routes." with two route cards. Steps: Book a Trip, Get E-Ticket, Show QR. Button "Staff Scanner".
2. Available Trips: "Choose your departure. Every trip has 30 booking spots." Date label, then trip cards: time, status tag, date and code (e.g. `SG-TM 0700`), from/to, progress bar, "18 / 30 booked", "12 spots available", button "Book Trip" or disabled "Fully Booked". Footer: "Bookings reserve a spot only. No seat selection is required."
3. Passenger Information: "One trip. One reserved spot." Trip summary, fields Student Name and Student ID (prefilled with a mock student), note "Please check your details", button "Confirm Booking", footer "You're reserving a spot, not a specific physical seat."
4. Booking Confirmation: "Your spot is reserved. You're all set." Booking summary, reference `SB-261012 0086`, button "Generate E-Ticket".
5. My E-Ticket: digital boarding pass (student name, ID, route, date, departure), **real QR code** of the booking reference, "Show this QR code to the bus staff when boarding.", the "Important boarding note", button "Save E-Ticket" then a "Ticket Saved!" screen with "Return Home".
6. My Booking: status tag, boarding pass, "Cancel before the 7:30 AM departure to release your spot.", buttons "View E-Ticket" and "Cancel Booking". Cancel opens a bottom sheet: "Are you sure you want to cancel this booking?" with "Keep Booking" / "Cancel Booking". Then "Booking cancelled!" / "Your spot has been released." with "Book Another Trip". Include a "Your trip has started" state where cancel is disabled ("Cancellation is no longer available").
7. If there is no booking, My Booking and E-Ticket show an empty state with a "Book a Trip" button.

**Bus Staff**
8. Staff Access: 4-digit PIN with a custom number pad (any 4 digits works in the prototype), "Continue", "Forgot your PIN? Contact your administrator."
9. Select Trip: list of trips with the selected one highlighted; fully booked trips can still be selected; button "Continue to Scanner".
10. Scan E-Ticket: selected trip card, camera frame, "Flashlight" and "Change Trip" buttons. In the prototype add a visible **"Simulate scan"** button that picks the result from the mock booking state.
11. Results: VALID TICKET (with "Confirm Boarding"), Boarding Confirmed (with "Scan Next Ticket"), and INVALID TICKET showing exactly one reason with "Scan Again". Add a small "Other scan outcomes" reference list.

## Architecture
- Packages to add: `provider`, `qr_flutter`. (Later: `http` and `mobile_scanner`. Do not add them yet.)
- Folders: `lib/theme/`, `lib/models/`, `lib/data/`, `lib/screens/student/`, `lib/screens/staff/`, `lib/widgets/`.
- Put all trip and booking logic in one `BookingStore extends ChangeNotifier` so the real FastAPI calls can replace it later without touching the screens.
- Replace `BookingService` (static list, random IDs) with the store. Booking references come from the store, in the format `SB-261012 0086`.
- Prefer `const` widgets, small reusable widgets (`TripCard`, `BoardingPass`, `StatusTag`, `PrimaryButton`) and named routes or `Navigator` with clear back behavior.

## Starter code

`lib/theme/app_theme.dart`
```dart
import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFFC2187E);
  static const primaryDark = Color(0xFF9E1166);
  static const bg = Color(0xFFFDF1F7);
  static const border = Color(0xFFF2D5E5);
  static const text = Color(0xFF2A1824);
  static const muted = Color(0xFF7C6371);
  static const ok = Color(0xFF1E8E5A);
  static const bad = Color(0xFFD6336C);
  static const badTint = Color(0xFFFDE3EC);
}

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
```

`lib/models/trip.dart`
```dart
class Trip {
  final String id;          // e.g. 'SG-TM 0700'
  final String from;
  final String to;
  final DateTime departure;
  int booked;
  static const int capacity = 30;

  Trip({
    required this.id,
    required this.from,
    required this.to,
    required this.departure,
    required this.booked,
  });

  int get spotsLeft => capacity - booked;
  bool get isFull => spotsLeft <= 0;
  bool get hasStarted => DateTime.now().isAfter(departure);
}
```

`lib/models/booking.dart`
```dart
enum BookingStatus { confirmed, cancelled, used }

class Booking {
  final String reference;   // 'SB-261012 0086'
  final String studentName;
  final String studentId;
  final Trip trip;
  BookingStatus status;

  Booking({
    required this.reference,
    required this.studentName,
    required this.studentId,
    required this.trip,
    this.status = BookingStatus.confirmed,
  });
}
// add: import 'trip.dart';
```

`lib/data/booking_store.dart`
```dart
import 'package:flutter/foundation.dart';
import '../models/booking.dart';
import '../models/trip.dart';

enum ScanResult { valid, notFound, cancelled, wrongTrip, alreadyUsed, expired }

class BookingStore extends ChangeNotifier {
  static const mockName = 'Amina A. Hassan';
  static const mockId = '24-01482';
  static const tctoIls = 'MSU-TCTO Sanga-Sanga';
  static const ilsTcto = 'MSU-ILS Tubig Mampallam';

  final List<Trip> trips = [
    _t('SG-TM 0700', tctoIls, ilsTcto, 7, 30, 18),
    _t('SG-TM 0800', ilsTcto, tctoIls, 8, 0, 30),
    _t('TM-SG 1630', tctoIls, ilsTcto, 16, 30, 22),
    _t('TM-SG 1700', tctoIls, ilsTcto, 17, 0, 14),
    _t('TM-SG 1730', ilsTcto, tctoIls, 17, 30, 30),
    _t('TM-SG 1800', tctoIls, ilsTcto, 18, 0, 9),
    _t('TM-SG 1830', ilsTcto, tctoIls, 18, 30, 26),
    _t('TM-SG 1900', tctoIls, ilsTcto, 19, 0, 30),
  ];

  static Trip _t(String id, String from, String to, int h, int m, int booked) =>
      Trip(id: id, from: from, to: to,
          departure: DateTime(2026, 10, 12, h, m), booked: booked);

  Booking? current;
  Trip? staffTrip;
  int _counter = 86;

  /// Returns null on success, or an error message.
  String? book(Trip trip, String name, String studentId) {
    if (trip.isFull) return 'This trip is fully booked.';
    if (trip.hasStarted) return 'This trip has already started.';
    trip.booked++;
    current = Booking(
      reference: 'SB-261012 ${(_counter++).toString().padLeft(4, '0')}',
      studentName: name,
      studentId: studentId,
      trip: trip,
    );
    notifyListeners();
    return null;
  }

  String? cancel() {
    final b = current;
    if (b == null || b.status != BookingStatus.confirmed) return 'Nothing to cancel.';
    if (b.trip.hasStarted) return 'Cancellation is no longer available.';
    b.status = BookingStatus.cancelled;
    b.trip.booked--;
    notifyListeners();
    return null;
  }

  ScanResult scan(Booking? b) {
    if (b == null) return ScanResult.notFound;
    if (b.status == BookingStatus.cancelled) return ScanResult.cancelled;
    if (b.status == BookingStatus.used) return ScanResult.alreadyUsed;
    if (staffTrip != null && b.trip != staffTrip) return ScanResult.wrongTrip;
    return ScanResult.valid;
  }

  void confirmBoarding(Booking b) {
    b.status = BookingStatus.used;
    notifyListeners();
  }
}
```

`lib/main.dart` (wire-up)
```dart
void main() => runApp(
  ChangeNotifierProvider(create: (_) => BookingStore(), child: const SchoolBusApp()),
);
// MaterialApp(theme: buildTheme(), home: const HomeScreen(), ...)
```

QR widget: `QrImageView(data: booking.reference, size: 180)` from `qr_flutter`. Dim it and show "Invalid" when the status is not `confirmed`.

## Deliverable
Implement everything above so that `flutter run` (Chrome or Android) lets me tap through the full student flow and the staff flow end to end. Keep the existing file names where they still make sense, delete unused ones, and finish with a short list of the files you created or changed. Do not build the backend yet. FastAPI and MySQL come later by swapping `BookingStore` for an API client.

## Visual reference
Match the clickable web prototype I reviewed with Claude (same screens, copy, colors and flow).
