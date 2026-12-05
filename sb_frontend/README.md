# sb_frontend — School Bus Student App

Flutter app for students to browse the default Mon–Fri bus schedule, book a
trip, and show their QR e-ticket at boarding.

## Student flow

- **Browse trips** — the calendar/shift picker offers Monday–Friday only
  (`isBookableWeekday`); the backend returns no weekend trips.
- **Book a seat** — enter name + student ID; the backend normalizes the ID
  (trim/collapse whitespace/uppercase) and enforces 30-spot capacity,
  started-trip and weekend rejections.
- **My Booking / E-Ticket** — the active booking is scoped to this device:
  the student ID entered at booking time is stored in `SharedPreferences`
  alongside the reference. On launch the app restores the booking by
  reference, or by student ID when no reference is stored, so another device
  or student never inherits someone else's active booking. Cancelling or a
  404 clears the stored identity.
- **Offline** — `OfflineNoticeCard` + `BookingStore.offlineError` handle
  network failures with a Try Again action.

## Staff scanning

Staff scanning lives in the dedicated **`sb_scanner`** app (passwordless,
opens straight into the scanner). `sb_frontend` has no staff screens, PIN
entry, scan helpers, or camera permissions; it is student-only.

## API

The app talks to `sb_backend` (FastAPI + MySQL). The booking lookup uses
`GET /bookings/lookup?student_id=...` (case-insensitive, whitespace-tolerant)
to restore active bookings by student ID.

## Tests

```bash
cd sb_frontend
flutter analyze
flutter test
```
