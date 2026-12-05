# sb_scanner — School Bus Staff Scanner (passwordless)

A dedicated Flutter scanner app for bus staff. It opens **directly into the
QR scanner and boarding confirmation flow** — there is no password or login
screen. Students keep booking in `sb_frontend`; staff verify e-tickets with
this app.

## What it does

1. **Trip selection** — staff pick the bus trip they are currently staffing
   (from the backend's default Mon–Fri schedule). This scopes every scan to
   that trip (`staffTripId`).
2. **QR scanning** — the app opens straight into the camera scanner
   (`mobile_scanner`). Scanning a student's e-ticket calls
   `POST /staff/scan` with the staffing trip.
3. **Boarding confirmation** — a valid ticket offers Confirm Boarding, which
   calls `POST /staff/confirm-boarding` and marks the booking `used`.
4. **Offline handling** — network failures surface `OfflineNoticeCard` with a
   Try Again action; the scanner resumes after connectivity returns.
5. **Manual entry** — staff can type a booking reference instead of scanning
   when the camera is unavailable.

Scan outcomes come from the backend: `valid`, `notFound`, `cancelled`,
`wrongTrip`, `alreadyUsed`, `expired`.

## Backend

Requires `sb_backend` running (default `http://localhost:8000`, Android
emulator `http://10.0.2.2:8000`):

```bash
cd ../sb_backend
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Override the base URL at build/run time with `--dart-define=API_BASE_URL=...`
when the server is not on the default host.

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
