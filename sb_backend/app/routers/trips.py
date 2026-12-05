from datetime import date, datetime, time, timedelta

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Trip
from app.schemas import TripOut, build_trip_out
from app.seed import generate_for_date


router = APIRouter(prefix="/trips", tags=["trips"])


@router.get("", response_model=list[TripOut])
def list_trips(
    db: Session = Depends(get_db),
    now: datetime = None,
    requested_date: date | None = Query(default=None, alias="date"),
):
    now = now or datetime.now()

    if requested_date is not None:
        # No bus service on weekends: return an empty list (not an error) so
        # the app can show its friendly no-service state for non-operating days.
        if requested_date.weekday() >= 5:
            return []
        # Auto-generate the default schedule for upcoming weekday dates that
        # are not seeded yet (e.g. dates picked beyond the startup window).
        if requested_date >= now.date():
            generate_for_date(db, requested_date)
        day_start = datetime.combine(requested_date, time.min)
        trips = (
            db.query(Trip)
            .filter(Trip.departure >= day_start)
            .filter(Trip.departure < day_start + timedelta(days=1))
            .order_by(Trip.departure.asc())
            .all()
        )
        return [build_trip_out(t, now) for t in trips]

    trips = db.query(Trip).order_by(Trip.departure.asc()).all()
    return [build_trip_out(t, now) for t in trips]
