from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Trip, Booking, BookingStatus
from app.schemas import (
    ScanOut, ScanResult, BookingOut,
    ConfirmBoardingOut, build_trip_out,
)


router = APIRouter(prefix="/staff", tags=["staff"])


@router.post("/scan", response_model=ScanOut)
def scan(reference: str, staff_trip_id: str | None = None, db: Session = Depends(get_db), now: datetime = None):
    now = now or datetime.now()
    # Treat a missing/blank trip id as "no staff trip": validate the ticket
    # without wrong-trip matching so scanning works on days with no trips.
    staff_trip_id = staff_trip_id.strip() if staff_trip_id else None

    booking = db.query(Booking).filter(Booking.reference == reference).first()
    if not booking:
        return ScanOut(
            result=ScanResult.not_found,
            message="Booking not found in system records.",
        )

    trip = booking.trip

    # A trip is over once its full end datetime (start + 30 minutes) has
    # passed. Block all scans for ended trips, even if the booking is still
    # confirmed. In-progress trips (start_dt <= now < end_dt) remain scannable.
    if now >= trip.end_dt:
        return ScanOut(
            result=ScanResult.expired,
            message="This trip has already ended. Scanning is no longer available.",
            booking=BookingOut.model_validate(booking, from_attributes=True),
            trip=build_trip_out(trip, now),
        )

    if booking.status == BookingStatus.cancelled:
        return ScanOut(
            result=ScanResult.cancelled,
            message="This booking has been cancelled by the student.",
            booking=BookingOut.model_validate(booking, from_attributes=True),
            trip=build_trip_out(trip, now),
        )

    if booking.status == BookingStatus.used:
        return ScanOut(
            result=ScanResult.already_used,
            message="This ticket has already been used and scanned previously.",
            booking=BookingOut.model_validate(booking, from_attributes=True),
            trip=build_trip_out(trip, now),
        )

    if staff_trip_id and trip.id != staff_trip_id:
        return ScanOut(
            result=ScanResult.wrong_trip,
            message="Ticket is for a different scheduled bus trip.",
            booking=BookingOut.model_validate(booking, from_attributes=True),
            trip=build_trip_out(trip, now),
        )

    return ScanOut(
        result=ScanResult.valid,
        message="Valid ticket. Proceed to confirm boarding.",
        booking=BookingOut.model_validate(booking, from_attributes=True),
        trip=build_trip_out(trip, now),
    )


@router.post("/confirm-boarding", response_model=ConfirmBoardingOut)
def confirm_boarding(reference: str, staff_trip_id: str | None = None, db: Session = Depends(get_db), now: datetime = None):
    now = now or datetime.now()
    # Same as /scan: an absent/blank trip id means general verification.
    staff_trip_id = staff_trip_id.strip() if staff_trip_id else None

    booking = (
        db.query(Booking)
        .filter(Booking.reference == reference)
        .with_for_update()
        .first()
    )
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    trip = (
        db.query(Trip)
        .filter(Trip.id == booking.trip_id)
        .with_for_update()
        .first()
    )
    if not trip:
        raise HTTPException(status_code=404, detail="Trip not found")

    if staff_trip_id and trip.id != staff_trip_id:
        raise HTTPException(status_code=409, detail="Ticket is for a different scheduled bus trip.")

    # Block boarding once the full end datetime (start + 30 minutes) has
    # passed. In-progress trips remain boardable until then.
    if now >= trip.end_dt:
        raise HTTPException(
            status_code=409,
            detail="This trip has already ended; boarding is no longer available.",
        )

    if booking.status == BookingStatus.used:
        raise HTTPException(status_code=409, detail="This ticket has already been used; duplicate boarding blocked.")

    if booking.status != BookingStatus.confirmed:
        raise HTTPException(status_code=400, detail=f"Cannot board; booking is {booking.status}.")

    booking.status = BookingStatus.used
    db.commit()
    db.refresh(booking)
    db.refresh(trip)

    return ConfirmBoardingOut(
        ok=True,
        message="Boarding confirmed successfully.",
        booking=BookingOut.model_validate(booking, from_attributes=True),
        trip=build_trip_out(trip, now),
    )
