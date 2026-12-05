from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Trip, Booking, BookingStatus
from app.schemas import (
    BookingCreate, BookingResponse, BookingOut, build_trip_out,
    normalize_student_id,
)
from app.student_service import ensure_student_for_booking

router = APIRouter(prefix="/bookings", tags=["bookings"])


def _reference_for(trip: Trip, booking_id: int) -> str:
    return f"SB-{trip.departure:%y%m%d} {booking_id:04d}"


@router.post("", response_model=BookingResponse, status_code=201)
def create_booking(payload: BookingCreate, db: Session = Depends(get_db), now: datetime = None):
    now = now or datetime.now()

    trip = (
        db.query(Trip)
        .filter(Trip.id == payload.trip_id)
        .with_for_update()
        .first()
    )
    if not trip:
        raise HTTPException(status_code=404, detail="Trip not found")

    # The default schedule runs Monday-Friday only; reject weekend dates.
    if trip.departure.weekday() >= 5:
        raise HTTPException(
            status_code=409, detail="Trips are not scheduled on weekends."
        )

    if trip.is_full:
        raise HTTPException(status_code=409, detail="This trip is fully booked.")

    if trip.has_started_at(now=now):
        raise HTTPException(status_code=400, detail="This trip has already started.")

    # Keep the passwordless students table in sync: a booking must always
    # belong to a registered student, even if they skipped /students/login.
    ensure_student_for_booking(
        db, payload.student_id, payload.student_name
    )

    booking = Booking(
        trip_id=trip.id,
        student_name=payload.student_name,
        student_id=payload.student_id,
        status=BookingStatus.confirmed,
        reference="TEMP",
    )
    db.add(booking)
    db.flush()  # assign auto-increment id

    booking.reference = _reference_for(trip, booking.id)
    trip.booked += 1
    db.commit()

    db.refresh(booking)
    db.refresh(trip)

    return BookingResponse(
        booking=BookingOut.model_validate(booking, from_attributes=True),
        trip=build_trip_out(trip, now),
    )


@router.get("/lookup", response_model=list[BookingResponse])
def lookup_bookings(
    student_id: str | None = Query(default=None, description="Student ID (case-insensitive, whitespace-tolerant)"),
    reference: str | None = Query(default=None, description="Booking reference, e.g. SB-261201 0086"),
    status: BookingStatus | None = Query(default=None, description="Filter by booking status"),
    db: Session = Depends(get_db),
):
    """Look up bookings by student_id and/or reference.

    Must be registered before /bookings/{reference} so 'lookup' is not
    interpreted as a booking reference. Returns a list (empty when nothing
    matches) so callers can filter active bookings client-side.
    """
    if student_id is None and reference is None:
        raise HTTPException(
            status_code=400,
            detail="Provide at least one of 'student_id' or 'reference'.",
        )

    query = db.query(Booking)

    if student_id is not None:
        try:
            normalized = normalize_student_id(student_id)
        except ValueError as e:
            raise HTTPException(status_code=400, detail=str(e)) from e
        query = query.filter(
            func.upper(func.trim(Booking.student_id)) == normalized
        )
    if reference is not None:
        query = query.filter(Booking.reference == reference.strip())
    if status is not None:
        query = query.filter(Booking.status == status)

    bookings = query.order_by(Booking.created_at.desc()).all()

    return [
        BookingResponse(
            booking=BookingOut.model_validate(b, from_attributes=True),
            trip=build_trip_out(b.trip),
        )
        for b in bookings
    ]


@router.get("/{reference}", response_model=BookingResponse)
def get_booking(reference: str, db: Session = Depends(get_db)):
    booking = (
        db.query(Booking)
        .filter(Booking.reference == reference)
        .first()
    )
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")
    trip = booking.trip
    return BookingResponse(
        booking=BookingOut.model_validate(booking, from_attributes=True),
        trip=build_trip_out(trip),
    )


@router.post("/{reference}/cancel", response_model=BookingResponse)
def cancel_booking(reference: str, db: Session = Depends(get_db), now: datetime = None):
    now = now or datetime.now()

    booking = (
        db.query(Booking)
        .filter(Booking.reference == reference)
        .with_for_update()
        .first()
    )
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    if booking.status != BookingStatus.confirmed:
        raise HTTPException(
            status_code=400, detail=f"Booking is {booking.status}, cannot cancel."
        )

    trip = (
        db.query(Trip)
        .filter(Trip.id == booking.trip_id)
        .with_for_update()
        .first()
    )
    if not trip:
        raise HTTPException(status_code=404, detail="Trip not found")

    if trip.has_started_at(now=now):
        raise HTTPException(status_code=400, detail="Cancellation is no longer available; trip has started.")

    booking.status = BookingStatus.cancelled
    trip.booked = max(trip.booked - 1, 0)
    db.commit()
    db.refresh(booking)
    db.refresh(trip)

    return BookingResponse(
        booking=BookingOut.model_validate(booking, from_attributes=True),
        trip=build_trip_out(trip, now),
    )
