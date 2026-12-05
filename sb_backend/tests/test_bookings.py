"""Backend tests for student_id normalization and booking lookup.

Runs against an in-memory SQLite database (see conftest.py); no MySQL needed.
"""

import re
from datetime import datetime, timedelta

import pytest
from fastapi.testclient import TestClient

from app.models import Trip, Booking, BookingStatus
from app.schedule import CAPACITY

TRIP_ID = "20300102-M1-0800"
STUDENT_ID_PATTERN = re.compile(r"^\d{2}-\d{5}$")


def _create_booking(
    client: TestClient,
    student_id: str = "24-68943",
    student_name: str = "Amina A. Hassan",
    trip_id: str = TRIP_ID,
):
    return client.post(
        "/bookings",
        json={
            "tripId": trip_id,
            "studentName": student_name,
            "studentId": student_id,
        },
    )


def _booking_student_id(client: TestClient, reference: str) -> str:
    resp = client.get(f"/bookings/{reference}")
    assert resp.status_code == 200, resp.text
    return resp.json()["booking"]["studentId"]


# ---------------------------------------------------------------------------
# Student ID normalization (write path)
# ---------------------------------------------------------------------------


def test_create_booking_trims_outer_whitespace(client, future_weekday_trip):
    resp = _create_booking(client, student_id="  24-68943  ")
    assert resp.status_code == 201, resp.text
    body = resp.json()
    assert body["booking"]["studentId"] == "24-68943"


@pytest.mark.parametrize(
    "bad_student_id",
    [
        "19-1786",    # Four digits after the dash instead of five.
        "24-689",     # Three digits after the dash instead of five.
        "24-689432",  # Six digits after the dash instead of five.
        "2468943",    # Missing dash.
        "24-6894a",   # Letters are not allowed.
        "24_68943",   # Wrong separator.
        "2-68943",    # Single leading digit instead of two.
    ],
)
def test_create_booking_rejects_malformed_student_id(
    client, future_weekday_trip, bad_student_id
):
    resp = _create_booking(client, student_id=bad_student_id)
    assert resp.status_code == 422, resp.text
    assert STUDENT_ID_PATTERN.fullmatch(bad_student_id.strip()) is None


def test_booking_out_echoes_normalized_id_on_fetch(client, future_weekday_trip):
    resp = _create_booking(client, student_id="  24-68943 ")
    ref = resp.json()["booking"]["reference"]
    assert _booking_student_id(client, ref) == "24-68943"


# ---------------------------------------------------------------------------
# Lookup by student_id (case-insensitive, whitespace-tolerant)
# ---------------------------------------------------------------------------


def test_lookup_by_student_id_matches_case_insensitively(
    client, future_weekday_trip
):
    _create_booking(client, student_id="24-68943")
    for query in ("24-68943", "24-68943", " 24-68943  "):
        resp = client.get("/bookings/lookup", params={"student_id": query})
        assert resp.status_code == 200, resp.text
        items = resp.json()
        assert len(items) == 1, f"query {query!r} -> {items}"
        assert items[0]["booking"]["studentId"] == "24-68943"


def test_lookup_returns_empty_list_for_unknown_student(
    client, future_weekday_trip
):
    resp = client.get("/bookings/lookup", params={"student_id": "00-00000"})
    assert resp.status_code == 200
    assert resp.json() == []


def test_lookup_requires_a_query_param(client):
    resp = client.get("/bookings/lookup")
    assert resp.status_code == 400


def test_lookup_rejects_malformed_student_id(client, future_weekday_trip):
    resp = client.get("/bookings/lookup", params={"student_id": "19-1786"})
    assert resp.status_code == 400
    assert "Invalid" in resp.json()["detail"]


def test_lookup_by_reference(client, future_weekday_trip):
    created = _create_booking(client).json()["booking"]
    resp = client.get(
        "/bookings/lookup", params={"reference": created["reference"]}
    )
    assert resp.status_code == 200, resp.text
    items = resp.json()
    assert len(items) == 1
    assert items[0]["booking"]["reference"] == created["reference"]


def test_lookup_filters_by_status(client, future_weekday_trip):
    created = _create_booking(client).json()["booking"]
    ref = created["reference"]

    confirmed = client.get(
        "/bookings/lookup",
        params={"student_id": "24-68943", "status": "confirmed"},
    ).json()
    assert len(confirmed) == 1
    assert confirmed[0]["booking"]["reference"] == ref

    # Cancel the booking, then the confirmed filter excludes it.
    cancel = client.post(f"/bookings/{ref}/cancel")
    assert cancel.status_code == 200, cancel.text
    confirmed = client.get(
        "/bookings/lookup",
        params={"student_id": "24-68943", "status": "confirmed"},
    ).json()
    assert confirmed == []
    cancelled = client.get(
        "/bookings/lookup",
        params={"student_id": "24-68943", "status": "cancelled"},
    ).json()
    assert len(cancelled) == 1
    assert cancelled[0]["booking"]["reference"] == ref


def test_lookup_combined_student_id_and_status(client, future_weekday_trip):
    _create_booking(client, student_id="24-68943")
    _create_booking(client, student_id="24-68944")
    items = client.get(
        "/bookings/lookup",
        params={"student_id": "24-68943", "status": "confirmed"},
    ).json()
    assert len(items) == 1
    assert items[0]["booking"]["studentId"] == "24-68943"


# ---------------------------------------------------------------------------
# Existing business rules stay intact
# ---------------------------------------------------------------------------


def test_booking_on_full_trip_rejected(client, db_session, future_weekday_trip):
    trip = db_session.query(Trip).filter(Trip.id == TRIP_ID).one()
    trip.booked = CAPACITY
    db_session.commit()

    resp = _create_booking(client)
    assert resp.status_code == 409
    assert "fully booked" in resp.json()["detail"].lower()


def test_booking_on_weekend_rejected(client, db_session):
    trip = Trip(
        id="20300105-M1-0800",  # 2030-01-05 is a Saturday
        from_location="MSU-TCTO Sanga-Sanga",
        to_location="MSU-ILS Tubig Mampallam",
        departure=datetime(2030, 1, 5, 8, 0),
        capacity=CAPACITY,
        booked=0,
    )
    db_session.add(trip)
    db_session.commit()

    resp = _create_booking(client, trip_id=trip.id)
    assert resp.status_code == 409
    assert "weekend" in resp.json()["detail"].lower()


def test_booking_on_started_trip_rejected(client, db_session):
    # Use a past weekday so the weekend rule never masks the started rule,
    # regardless of which day the suite runs on.
    departure = datetime.now() - timedelta(minutes=5)
    while departure.weekday() >= 5:
        departure -= timedelta(days=1)
    trip = Trip(
        id="20300102-A1-1330",
        from_location="MSU-TCTO Sanga-Sanga",
        to_location="MSU-ILS Tubig Mampallam",
        departure=departure,
        capacity=CAPACITY,
        booked=0,
    )
    db_session.add(trip)
    db_session.commit()

    resp = _create_booking(client, trip_id=trip.id)
    assert resp.status_code == 400
    assert "already started" in resp.json()["detail"].lower()


def test_cancel_releases_a_spot(client, future_weekday_trip):
    created = _create_booking(client).json()
    ref = created["booking"]["reference"]
    trip_before = created["trip"]
    assert trip_before["booked"] == 1

    cancel = client.post(f"/bookings/{ref}/cancel")
    assert cancel.status_code == 200, cancel.text
    assert cancel.json()["booking"]["status"] == "cancelled"
    assert cancel.json()["trip"]["booked"] == 0


def test_cancel_unknown_reference_404(client):
    resp = client.post("/bookings/SB-000000 0000/cancel")
    assert resp.status_code == 404


def test_get_booking_by_reference_still_works(client, future_weekday_trip):
    created = _create_booking(client).json()["booking"]
    resp = client.get(f"/bookings/{created['reference']}")
    assert resp.status_code == 200
    assert resp.json()["booking"]["reference"] == created["reference"]
    assert resp.json()["trip"]["id"] == TRIP_ID


def test_lookup_route_not_shadowed_by_reference_route(client, future_weekday_trip):
    """GET /bookings/lookup must resolve to the lookup handler, not 404."""
    resp = client.get(
        "/bookings/lookup", params={"student_id": "24-01482"}
    )
    assert resp.status_code == 200
