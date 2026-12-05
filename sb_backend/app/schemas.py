from datetime import date, datetime
from enum import Enum as PyEnum
from typing import Optional
import re
from pydantic import BaseModel, ConfigDict, field_validator

from app.models import Student, Trip
from app.schedule import label_for, shift_for


def to_camel(string: str) -> str:
    return re.sub(r"_([a-z])", lambda m: m.group(1).upper(), string)


STUDENT_ID_PATTERN = re.compile(r"^\d{2}-\d{5}$")


def normalize_person_name(raw: str) -> str:
    """Trim a name and collapse repeated internal whitespace.

    Raises ValueError when the normalized value is empty so Pydantic returns a
    clear 422 validation error for blank first/last names.
    """
    if raw is None:
        return raw
    normalized = re.sub(r"\s+", " ", raw.strip())
    if not normalized:
        raise ValueError("This field is required.")
    return normalized


def normalize_student_id(raw: str) -> str:
    r"""Normalize a student id on write/output.

    Trims outer whitespace, collapses internal whitespace to single spaces,
    and uppercases. e.g. '  24-01482  ' -> '24-01482'.

    Raises ValueError when the normalized value does not match the strict
    student ID format ^\d{2}-\d{5}$ (two digits, a dash, and five digits,
    e.g. '24-68943'). Malformed IDs are rejected on write and lookup.
    """
    if raw is None:
        return raw
    normalized = re.sub(r"\s+", " ", raw.strip()).upper()
    if not STUDENT_ID_PATTERN.fullmatch(normalized):
        raise ValueError(
            "Invalid ID number. Expected format: two digits, a dash, and "
            "five digits (e.g. 24-68943)."
        )
    return normalized


class CamelModel(BaseModel):
    model_config = ConfigDict(alias_generator=to_camel, populate_by_name=True)


class ScanResult(str, PyEnum):
    valid = "valid"
    not_found = "notFound"
    cancelled = "cancelled"
    wrong_trip = "wrongTrip"
    already_used = "alreadyUsed"
    expired = "expired"


class TripOut(CamelModel):
    id: str
    from_location: str
    to_location: str
    departure: datetime
    booked: int
    capacity: int
    spots_left: int
    is_full: bool
    has_started: bool
    has_ended: bool
    is_ended: bool
    date: date
    shift: str
    label: str
    time: str


def build_trip_out(trip: Trip, now: datetime | None = None) -> TripOut:
    """Build a TripOut including the schedule info (date, shift, label, time).

    Shared by the trips, bookings, and staff routers so every response that
    embeds a trip carries the same schedule fields.
    """
    now = now or datetime.now()
    departure = trip.departure
    has_started = trip.has_started_at(now=now)
    has_ended = trip.has_ended_at(now=now)
    return TripOut(
        id=trip.id,
        from_location=trip.from_location,
        to_location=trip.to_location,
        departure=departure,
        booked=trip.booked,
        capacity=trip.capacity,
        spots_left=trip.spots_left,
        is_full=trip.is_full,
        has_started=has_started,
        has_ended=has_ended,
        is_ended=has_ended,
        date=departure.date(),
        shift=shift_for(departure),
        label=label_for(departure),
        time=departure.strftime("%H:%M"),
    )


class BookingOut(CamelModel):
    id: int
    reference: str
    trip_id: str
    student_name: str
    student_id: str
    status: str
    created_at: datetime
    trip: Optional[TripOut] = None

    @field_validator("student_id")
    @classmethod
    def _norm_student_id_out(cls, v: str) -> str:
        return normalize_student_id(v)


class BookingCreate(CamelModel):
    trip_id: str
    student_name: str
    student_id: str

    @field_validator("student_id")
    @classmethod
    def _norm_student_id_in(cls, v: str) -> str:
        return normalize_student_id(v)


class BookingResponse(CamelModel):
    booking: BookingOut
    trip: TripOut


class StudentLoginRequest(CamelModel):
    """Passwordless login: Student ID plus the student's first and last name."""

    student_id: str
    first_name: str
    last_name: str

    @field_validator("student_id")
    @classmethod
    def _norm_student_id_in(cls, v: str) -> str:
        return normalize_student_id(v)

    @field_validator("first_name", "last_name")
    @classmethod
    def _norm_name_in(cls, v: str) -> str:
        return normalize_person_name(v)


class StudentOut(BaseModel):
    """Student login response (snake_case, as documented for this endpoint)."""

    id: int
    student_id: str
    first_name: str
    last_name: str
    full_name: str
    created_at: datetime
    is_new: bool


def build_student_out(student: Student, *, is_new: bool) -> StudentOut:
    return StudentOut(
        id=student.id,
        student_id=student.student_id,
        first_name=student.first_name,
        last_name=student.last_name,
        full_name=student.full_name,
        created_at=student.created_at,
        is_new=is_new,
    )


class ScanOut(CamelModel):
    result: ScanResult
    message: str
    booking: Optional[BookingOut] = None
    trip: Optional[TripOut] = None


class ConfirmBoardingOut(CamelModel):
    ok: bool
    message: str
    booking: BookingOut
    trip: TripOut
