# sb_scanner — School Bus Staff Scanner (passwordless)

A dedicated Flutter scanner app for bus staff. It opens **directly into the
QR scanner and boarding confirmation flow** — there is no password or login
screen. Students keep booking in `sb_frontend`; staff verify e-tickets with
this app.

## What it does

1. **Trip selection (required when trips exist)** — staff pick the bus trip
   they are currently staffing (from the backend's default Mon–Fri schedule).
   Selecting a trip scopes scans to it (`staffTripId`) and enables trip
   matching. If today has no scheduled trips (weekends or non-operating days),
   the app shows a clear "No trips scheduled today" indicator and loads the
   next available weekday's trips so staff can still select one and scan.
   **Open Scanner is enabled only after selecting a trip**; if no schedule is
   available at all, it falls back to general verification.
2. **QR scanning** — the app opens straight into the camera scanner
   (`mobile_scanner`). Scanning a student's e-ticket calls
   `POST /staff/scan` with the staffing trip. The backend returns `wrongTrip`
   when the e-ticket belongs to a different trip; only days with no trips at
   all are validated without trip matching.
3. **Confirm trip match** — the result screen explicitly compares the
   ticket's trip with the selected trip. A match shows "Trip Match Confirmed"
   with the passenger's details and enables Confirm Boarding; a mismatch shows
   "Wrong Trip" with both the ticket's trip and the selected trip, and blocks
   boarding.
4. **Boarding confirmation** — a matched, valid ticket offers Confirm
   Boarding, which calls `POST /staff/confirm-boarding` and marks the booking
   `used`.
5. **Offline handling** — network failures surface `OfflineNoticeCard` with a
   Try Again action; the scanner resumes after connectivity returns.
6. **Manual entry** — staff can type a booking reference instead of scanning
   when the camera is unavailable.

Scan outcomes come from the backend: `valid`, `notFound`, `cancelled`,
`wrongTrip`, `alreadyUsed`, `expired`.

## Backend

By default the app talks to the hosted backend at
`https://ccc181-school-bus.onrender.com` (see `lib/config/api_config.dart`).
No local server is required for a normal build or run.

To point the app at a local `sb_backend` instead, start it:

```bash
cd ../sb_backend
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

then override the base URL at build/run time:

```bash
# desktop/web
flutter run --dart-define=API_BASE_URL=http://localhost:8000
# Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`--dart-define=API_BASE_URL=...` takes precedence over the built-in default
on every platform.

## Layout

```
lib/
├── main.dart                 # ScannerStore provider + app entry (no login)
├── config/api_config.dart    # base URL resolution
├── data/scanner_store.dart   # trips, staffTrip, scan + confirm + offline
├── models/                   # trip, booking, scan_result
├── screens/
│   ├── select_trip_screen.dart   # pick the trip being staffed
│   ├── scanner_home_screen.dart  # camera scanner + manual entry
│   └── scan_result_screen.dart   # outcome + confirm boarding
├── services/api_client.dart  # /staff/scan, /staff/confirm-boarding, /trips
├── theme/app_theme.dart
└── widgets/offline_notice_card.dart
```

## Tests

```bash
cd sb_scanner
flutter analyze
flutter test
```
