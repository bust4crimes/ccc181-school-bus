"""Tests for full date+time trip status and ended-trip scan guards.

Every trip has an exact ``start_dt`` (calendar date + scheduled time) and an
``end_dt`` 30 minutes later. Status must compare against those full datetimes,
never the time-of-day alone, so a future-date trip is not considered started
or ended just because its clock time has already passed today.
"""

from datetime import datetime, timedelta

from fastapi.testclient import TestClient

from app.models import Booking, BookingStatus, Trip
from app.schedule import CAPACITY


# 2030-01-02 is a Wednesday, always a valid weekday far in the future.
FUTURE_DATE = "2030-01-02"
FUTURE_TRIP_ID = "20300102-M1-0800"
FUTURE_DEPARTURE = datetime(2030, 1, 2, 8, 0)


def _add_trip(
    db_session,
    *,
    departure: datetime,
    trip_id: str,
    booked: int = 0,
) -> Trip:
    trip = Trip(
        id=trip_id,
        from_location="MSU-TCTO Sanga-Sanga",
        to_location="MSU-ILS Tubig Mampallam",
        departure=departure,
        capacity=CAPACITY,
        booked=booked,
    )
    db_session.add(trip)
    db_session.commit()
    return trip


def _add_booking(
    db_session,
    trip: Trip,
    *,
    reference: str = "SB-TEST 0001",
    status: BookingStatus = BookingStatus.confirmed,
) -> Booking:
    booking = Booking(
        reference=reference,
        trip_id=trip.id,
        student_name="Amina A. Hassan",
        student_id="24-01482",
        status=status,
        created_at=datetime.now(),
    )
    db_session.add(booking)
    db_session.commit()
    return booking


def _status_for(
    client: TestClient,
    *,
    trip_id: str,
    date_str: str,
    now: datetime,
) -> dict:
    """Fetch GET /trips for a date and return the requested trip's status."""
    resp = client.get(
        "/trips",
        params={"date": date_str, "now": now.isoformat()},
    )
    assert resp.status_code == 200, resp.text
    match = next((t for t in resp.json() if t["id"] == trip_id), None)
    assert match is not None, f"trip {trip_id} missing from {resp.json()}"
    return match


# ---------------------------------------------------------------------------
# Trip status uses the full start/end datetime
# ---------------------------------------------------------------------------


def test_upcoming_trip_is_not_started_or_ended(client, db_session):
    _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )

    trip = _status_for(
        client,
        trip_id=FUTURE_TRIP_ID,
        date_str=FUTURE_DATE,
        now=datetime(2030, 1, 2, 7, 30),
    )

    assert trip["hasStarted"] is False
    assert trip["hasEnded"] is False
    assert trip["isEnded"] is False


def test_trip_at_start_is_started_but_not_ended(client, db_session):
    _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )

    trip = _status_for(
        client,
        trip_id=FUTURE_TRIP_ID,
        date_str=FUTURE_DATE,
        now=FUTURE_DEPARTURE,
    )

    assert trip["hasStarted"] is True
    assert trip["hasEnded"] is False
    assert trip["isEnded"] is False


def test_in_progress_trip_is_started_but_not_ended(client, db_session):
    _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )

    trip = _status_for(
        client,
        trip_id=FUTURE_TRIP_ID,
        date_str=FUTURE_DATE,
        now=FUTURE_DEPARTURE + timedelta(minutes=10),
    )

    assert trip["hasStarted"] is True
    assert trip["hasEnded"] is False
    assert trip["isEnded"] is False


def test_trip_at_end_is_started_and_ended(client, db_session):
    _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )

    trip = _status_for(
        client,
        trip_id=FUTURE_TRIP_ID,
        date_str=FUTURE_DATE,
        now=FUTURE_DEPARTURE + timedelta(minutes=30),
    )

    assert trip["hasStarted"] is True
    assert trip["hasEnded"] is True
    assert trip["isEnded"] is True


def test_trip_after_end_is_started_and_ended(client, db_session):
    _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )

    trip = _status_for(
        client,
        trip_id=FUTURE_TRIP_ID,
        date_str=FUTURE_DATE,
        now=FUTURE_DEPARTURE + timedelta(minutes=45),
    )

    assert trip["hasStarted"] is True
    assert trip["hasEnded"] is True
    assert trip["isEnded"] is True


def test_past_date_trip_is_started_and_ended(client, db_session):
    departure = datetime(2020, 1, 2, 8, 0)  # Thursday
    _add_trip(
        db_session,
        departure=departure,
        trip_id="20200102-M1-0800",
    )

    trip = _status_for(
        client,
        trip_id="20200102-M1-0800",
        date_str="2020-01-02",
        now=datetime(2026, 12, 4, 9, 0),
    )

    assert trip["hasStarted"] is True
    assert trip["hasEnded"] is True
    assert trip["isEnded"] is True


def test_future_date_trip_ignores_todays_clock_time(client, db_session):
    """8:00 AM has passed today, but the trip is on a future date."""
    _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )

    trip = _status_for(
        client,
        trip_id=FUTURE_TRIP_ID,
        date_str=FUTURE_DATE,
        now=datetime(2026, 12, 4, 9, 0),
    )

    assert trip["hasStarted"] is False
    assert trip["hasEnded"] is False
    assert trip["isEnded"] is False


# ---------------------------------------------------------------------------
# Scan / boarding guards on ended trips
# ---------------------------------------------------------------------------


def test_scan_blocked_on_ended_trip(client, db_session):
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    _add_booking(db_session, trip)

    resp = client.post(
        "/staff/scan",
        params={
            "reference": "SB-TEST 0001",
            "staff_trip_id": trip.id,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=30)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["result"] == "expired"
    assert "ended" in body["message"].lower()
    assert body["trip"]["hasEnded"] is True


def test_scan_allowed_during_in_progress_trip(client, db_session):
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    _add_booking(db_session, trip)

    resp = client.post(
        "/staff/scan",
        params={
            "reference": "SB-TEST 0001",
            "staff_trip_id": trip.id,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["result"] == "valid"
    assert body["trip"]["hasStarted"] is True
    assert body["trip"]["hasEnded"] is False


def test_confirm_boarding_blocked_on_ended_trip(client, db_session):
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    _add_booking(db_session, trip)

    resp = client.post(
        "/staff/confirm-boarding",
        params={
            "reference": "SB-TEST 0001",
            "staff_trip_id": trip.id,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=30)).isoformat(),
        },
    )

    assert resp.status_code == 409, resp.text
    assert "ended" in resp.json()["detail"].lower()


def test_confirm_boarding_allowed_during_in_progress_trip(client, db_session):
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    booking = _add_booking(db_session, trip)

    resp = client.post(
        "/staff/confirm-boarding",
        params={
            "reference": booking.reference,
            "staff_trip_id": trip.id,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["ok"] is True
    assert body["booking"]["status"] == "used"


# ---------------------------------------------------------------------------
# Scanning without a staff trip (general verification)
# ---------------------------------------------------------------------------


def test_scan_without_staff_trip_returns_valid(client, db_session):
    """Omitting staff_trip_id must not 422/404; it skips wrong-trip matching."""
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    _add_booking(db_session, trip)

    resp = client.post(
        "/staff/scan",
        params={
            "reference": "SB-TEST 0001",
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["result"] == "valid"
    assert body["trip"]["id"] == trip.id


def test_scan_with_blank_staff_trip_returns_valid(client, db_session):
    """A blank staff_trip_id behaves like an absent one."""
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    _add_booking(db_session, trip)

    resp = client.post(
        "/staff/scan",
        params={
            "reference": "SB-TEST 0001",
            "staff_trip_id": "",
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    assert resp.json()["result"] == "valid"


def test_confirm_boarding_without_staff_trip_succeeds(client, db_session):
    trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    booking = _add_booking(db_session, trip)

    resp = client.post(
        "/staff/confirm-boarding",
        params={
            "reference": booking.reference,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["ok"] is True
    assert body["booking"]["status"] == "used"


# ---------------------------------------------------------------------------
# Wrong-trip matching
# ---------------------------------------------------------------------------


def test_scan_wrong_trip_returns_wrong_trip(client, db_session):
    ticket_trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    other_trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE + timedelta(minutes=45),
        trip_id="20300102-M2-0845",
    )
    _add_booking(db_session, ticket_trip)

    resp = client.post(
        "/staff/scan",
        params={
            "reference": "SB-TEST 0001",
            "staff_trip_id": other_trip.id,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["result"] == "wrongTrip"
    assert "different" in body["message"].lower()
    # The response must identify the trip the ticket belongs to; the client
    # already tracks the staff member's selected trip for the comparison.
    assert body["trip"]["id"] == ticket_trip.id
    assert body["booking"]["tripId"] == ticket_trip.id


def test_confirm_boarding_wrong_trip_rejected(client, db_session):
    ticket_trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE,
        trip_id=FUTURE_TRIP_ID,
    )
    other_trip = _add_trip(
        db_session,
        departure=FUTURE_DEPARTURE + timedelta(minutes=45),
        trip_id="20300102-M2-0845",
    )
    booking = _add_booking(db_session, ticket_trip)

    resp = client.post(
        "/staff/confirm-boarding",
        params={
            "reference": booking.reference,
            "staff_trip_id": other_trip.id,
            "now": (FUTURE_DEPARTURE + timedelta(minutes=10)).isoformat(),
        },
    )

    assert resp.status_code == 409, resp.text
    assert "different" in resp.json()["detail"].lower()

    db_session.refresh(booking)
    assert booking.status == BookingStatus.confirmed
