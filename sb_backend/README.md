# sb_backend — School Bus App API (FastAPI + MySQL)

Backend for the School Bus Flutter app. Keeps all business rules — the default
recurring Mon–Fri schedule, trip codes, capacity (30 spots/trip), booking
reference format (`SB-YYMMDD ####`), and scan outcomes — consistent with
`sb_frontend` (`BookingStore`).

## Default schedule (Mon–Fri baseline)

The bus runs **Monday to Friday only** — no trips on Saturday or Sunday. Both
shifts start at `MSU-TCTO Sanga-Sanga` and alternate with
`MSU-ILS Tubig Mampallam`. 11 trips per weekday, 30 booking spots each, with a
15-minute boarding/turnaround gap between trips:

| Label | Time | Route |
| --- | --- | --- |
| M1 | 08:00–08:30 | MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam |
| M2 | 08:45–09:15 | MSU-ILS Tubig Mampallam → MSU-TCTO Sanga-Sanga |
| M3 | 09:30–10:00 | MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam |
| M4 | 10:15–10:45 | MSU-ILS Tubig Mampallam → MSU-TCTO Sanga-Sanga |
| M5 | 11:00–11:30 | MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam |
| A1 | 13:30–14:00 | MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam |
| A2 | 14:15–14:45 | MSU-ILS Tubig Mampallam → MSU-TCTO Sanga-Sanga |
| A3 | 15:00–15:30 | MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam |
| A4 | 15:45–16:15 | MSU-ILS Tubig Mampallam → MSU-TCTO Sanga-Sanga |
| A5 | 16:30–17:00 | MSU-TCTO Sanga-Sanga → MSU-ILS Tubig Mampallam |
| A6 | 17:15–17:30 | MSU-ILS Tubig Mampallam → MSU-TCTO Sanga-Sanga |

The schedule is generated for **active/upcoming weekdays** (today → +14 days,
weekends skipped). Trip ids are unique per day:
`{YYYYMMDD}-{LABEL}-{HHMM}`, e.g. `20261201-M1-0800`.

## Project structure
```
sb_backend/
├── sql/schema.sql            # MySQL DDL (tables; no static trip seed)
├── app/
│   ├── main.py               # FastAPI app, CORS, routers, startup seeding
│   ├── config.py             # pydantic-settings (.env)
│   ├── database.py           # SQLAlchemy engine / session
│   ├── models.py             # Trip, Booking, Student ORM models
│   ├── schemas.py            # Pydantic v2 schemas + shared response builders
│   ├── schedule.py           # Default Mon-Fri trip templates + helpers
│   ├── seed.py               # ensure_schedule(): idempotent schedule seeding
│   ├── student_service.py    # Split names + ensure a booking's student exists
│   └── routers/
│       ├── trips.py          # GET /trips
│       ├── bookings.py       # POST /bookings, GET /bookings/lookup, GET /bookings/{ref}, POST /bookings/{ref}/cancel
│       ├── students.py       # POST /students/login (passwordless)
│       └── staff.py          # POST /staff/scan, /staff/confirm-boarding
├── requirements.txt
├── .env.example
├── README.md
└── tests/                    # pytest suite (in-memory SQLite, no MySQL needed)
    ├── conftest.py
    ├── test_bookings.py
    ├── test_students.py
    └── test_trips.py
```

## Tests

The backend test suite runs entirely against an in-memory SQLite database, so
no MySQL server needs to be running:

```bash
cd sb_backend
python -m pip install -r requirements.txt   # includes pytest + httpx
python -m pytest tests -q
```

Covers student_id normalization, case-insensitive lookup, filtering by status,
the intact booking rules (capacity 409, weekend 409, started-trip 400,
cancellation releasing a spot), full date+time trip status, and ended-trip
scan/boarding guards. The suite never connects to MySQL.

## Setup

### 1. Python environment
```bash
cd sb_backend
python -m venv .venv
# Windows: .venv\Scripts\Activate.ps1
# macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# edit .env with your MySQL credentials (or set DATABASE_URL directly)
```

`DATABASE_URL` is optional: when set (e.g.
`mysql+pymysql://user:pass@host:3306/sb_app`) it overrides the `MYSQL_*`
settings. `CORS_ORIGINS` is a comma-separated allow-list, or `*` for any
origin.

### 2. MySQL database
```bash
mysql -u root -p < sql/schema.sql
```
This creates database `sb_app` and the `trips`/`bookings`/`students` tables. The
backend also calls `Base.metadata.create_all(...)` on startup, so an existing
database gets the new `students` table without dropping trips or bookings. The default
Mon–Fri trip schedule is **generated automatically when the backend starts**:
on every startup the seeder purges stale, legacy and weekend trips and
idempotently inserts the weekday schedule for today → +14 days. To seed
manually without running the server:
```bash
python -m app.seed
```

### 3. Run
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```
Swagger UI: http://localhost:8000/docs

## Business rules enforced
- Default Mon–Fri schedule: 11 trips per weekday (M1–M5 morning 8:00 AM –
  11:30 AM, A1–A6 afternoon 1:30 PM – 5:30 PM), 30 spots/trip, 15-minute
  boarding/turnaround gap, both shifts starting at Sanga-Sanga. No weekend
  trips; bookings on weekend dates are rejected (`409`).
- `GET /trips` returns each trip with `date` (YYYY-MM-DD), `shift`
  (`morning`/`afternoon`), `label` (M1–A6), `time` (HH:MM) plus the full
  `departure` timestamp.
- 30 booking spots per trip; `confirmed` + `used` never exceed capacity
  (row-level `SELECT ... FOR UPDATE` inside transactions).
- No seat numbers; one confirmed booking = 1 spot.
- Passwordless `students` accounts: `POST /students/login` stores
  `first_name`/`last_name` separately and matches both case-insensitively for
  an existing Student ID. Creating a booking also creates the students row if
  it is missing; bookings keep the combined `student_name` for compatibility.
- Statuses: `confirmed`, `cancelled`, `used`.
- Booking on a full trip → `409`; on a started trip → `400`.
- Cancellation only before trip departure; frees 1 spot (`booked -= 1`) inside a transaction.
- Scan returns one reason: `valid`, `notFound`, `cancelled`, `wrongTrip`, `alreadyUsed`, `expired`. Does not mark used.
- Confirm-boarding sets `confirmed` -> `used` inside a transaction; duplicate boarding blocked (`409`).
- Reference format: `SB-YYMMDD ####` derived from the trip's departure date
  (counter seeded at 86).

## Quick verification (curl)

Health:
```bash
curl http://localhost:8000/health
```

Passwordless student login (first use creates the student; an existing Student
ID with a different name returns `409`):
```bash
curl -X POST http://localhost:8000/students/login \
  -H "Content-Type: application/json" \
  -d '{"student_id":"22-12345","first_name":"Amina","last_name":"Hassan"}'
```

List trips — weekday schedule for the next two weeks, each trip showing
`date`, `shift`, `label` and `time`:
```bash
curl http://localhost:8000/trips
```

Book a seat (use any upcoming trip id from `/trips`, e.g. the next weekday's
`M1`):
```bash
curl -X POST http://localhost:8000/bookings \
  -H "Content-Type: application/json" \
  -d '{"tripId":"20261201-M1-0800","studentName":"Amina A. Hassan","studentId":"24-01482"}'
```

Book on a full or already-started trip → `409` / `400`. Bookings on weekend
dates are rejected with `409 Trips are not scheduled on weekends.`

Look up / cancel a booking (reference from the booking response):
```bash
curl http://localhost:8000/bookings/SB-261201%200086
curl -X POST http://localhost:8000/bookings/SB-261201%200086/cancel
```

Look up bookings by **student ID** (case-insensitive, whitespace-tolerant;
returns a list, empty when nothing matches):
```bash
curl "http://localhost:8000/bookings/lookup?student_id=24-01482"
curl "http://localhost:8000/bookings/lookup?student_id=24-01482&status=confirmed"
curl "http://localhost:8000/bookings/lookup?student_id=%2024-01482%20"
```

Look up by booking reference through the same endpoint (also returns a list):
```bash
curl "http://localhost:8000/bookings/lookup?reference=SB-261201%200086"
```

Student IDs are normalized on write and output: outer whitespace is trimmed,
internal whitespace collapsed, and the value is uppercased
(`"  24-01482  "` -> `"24-01482"`). Lookup matches `UPPER(TRIM(student_id))`,
so stored values match regardless of case or surrounding whitespace.

Scan a ticket (use the trip id the staff member is staffing):
```bash
curl -X POST "http://localhost:8000/staff/scan?reference=SB-261201%200086&staffTripId=20261201-M1-0800"
```

Scan reasons to test:
- `notFound`: reference `SB-260101 9999`
- `cancelled`: after cancelling a booking
- `wrongTrip`: valid booking but `staffTripId` different from booking's trip
- `alreadyUsed`: after confirm-boarding
- `expired`: trip has ended (`start_dt + 30 minutes` has passed)

Confirm boarding (marks `used`; second attempt returns 409):
```bash
curl -X POST "http://localhost:8000/staff/confirm-boarding?reference=SB-261201%200086&staffTripId=20261201-M1-0800"
# repeat -> 409 already used
```
