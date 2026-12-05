"""Tests for the passwordless students login and booking integration."""

from app.models import Student

TRIP_ID = "20300102-M1-0800"


def _login(client, student_id="22-12345", first_name="Amina", last_name="Hassan"):
    return client.post(
        "/students/login",
        json={
            "student_id": student_id,
            "first_name": first_name,
            "last_name": last_name,
        },
    )


def test_login_creates_a_new_student(client):
    resp = _login(client, student_id=" 22-12345 ", first_name="  Amina  ",
                  last_name="  A.   Hassan ")

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["student_id"] == "22-12345"
    assert body["first_name"] == "Amina"
    assert body["last_name"] == "A. Hassan"
    assert body["full_name"] == "Amina A. Hassan"
    assert body["is_new"] is True
    assert body["id"] > 0
    assert body["created_at"]


def test_login_returns_existing_student_when_name_matches_case_insensitively(client):
    created = _login(client).json()

    resp = _login(
        client,
        student_id="22-12345",
        first_name="aMiNa",
        last_name="hASSAN",
    )

    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["id"] == created["id"]
    assert body["is_new"] is False
    assert body["full_name"] == "Amina Hassan"


def test_login_rejects_a_different_name_for_an_existing_student(client):
    _login(client)

    resp = _login(
        client,
        student_id="22-12345",
        first_name="Maria",
        last_name="Cruz",
    )

    assert resp.status_code == 409, resp.text
    detail = resp.json()["detail"].lower()
    assert "already registered" in detail
    assert "different name" in detail


def test_login_validates_required_fields(client):
    blank_name = _login(client, first_name="   ", last_name="Hassan")
    assert blank_name.status_code == 422

    malformed_id = _login(client, student_id="22-1234")
    assert malformed_id.status_code == 422


def test_booking_creates_the_student_when_missing(client, db_session,
                                                  future_weekday_trip):
    resp = client.post(
        "/bookings",
        json={
            "trip_id": TRIP_ID,
            "student_name": "Budi B. Santoso",
            "student_id": "24-68943",
        },
    )
    assert resp.status_code == 201, resp.text

    student = (
        db_session.query(Student)
        .filter(Student.student_id == "24-68943")
        .one()
    )
    assert student.first_name == "Budi"
    assert student.last_name == "B. Santoso"
