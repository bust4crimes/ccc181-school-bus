"""Seed/generate the default Mon-Fri schedule into the sb_app database.

Called automatically at app startup (app.main lifespan) and runnable manually:

    python -m app.seed
"""

from datetime import date, datetime, time, timedelta

from sqlalchemy.orm import Session

from app.database import Base, SessionLocal, engine
from app.models import Trip
from app.schedule import CAPACITY, TRIP_ID_PATTERN, TRIP_TEMPLATES, trip_id_for

# How many days ahead of today the schedule is generated for.
SEED_HORIZON_DAYS = 14


def _new_trips_for_day(day: date, existing_ids: set[str]) -> list[Trip]:
    """Trip rows for a single day; weekends yield none, existing ids are skipped."""
    if day.weekday() >= 5:  # Monday=0 .. Friday=4; no service Sat/Sun
        return []
    new_trips: list[Trip] = []
    for tmpl in TRIP_TEMPLATES:
        trip_id = trip_id_for(day, tmpl.label, tmpl.departure_time)
        if trip_id in existing_ids:
            continue
        existing_ids.add(trip_id)
        new_trips.append(
            Trip(
                id=trip_id,
                from_location=tmpl.from_location,
                to_location=tmpl.to_location,
                departure=datetime.combine(day, tmpl.departure_time),
                capacity=CAPACITY,
                booked=0,
            )
        )
    return new_trips


def generate_for_date(db: Session, day: date) -> int:
    """Auto-generate the default 11-trip weekday schedule for one date.

    Used when a student picks a calendar date beyond the seeded window:
    weekend dates get no trips and past dates are never generated. Idempotent.
    Returns the number of trips inserted.
    """
    if day.weekday() >= 5 or day < datetime.now().date():
        return 0
    existing_ids = {row[0] for row in db.query(Trip.id).all()}
    new_trips = _new_trips_for_day(day, existing_ids)
    if new_trips:
        db.add_all(new_trips)
        db.commit()
    return len(new_trips)


def ensure_schedule(
    db: Session, today: date | None = None, horizon_days: int = SEED_HORIZON_DAYS
) -> int:
    """Purge stale/legacy/weekend trips and create the default weekday schedule.

    Idempotent: existing schedule trips are kept, only missing ones are added.
    Returns the number of trips inserted.
    """
    today = today or datetime.now().date()
    today_start = datetime.combine(today, time.min)
    end_day = today + timedelta(days=horizon_days)

    # Drop trips that are in the past, fall on a weekend, or predate the
    # default Mon-Fri schedule (old seed ids like 'SG-TM 0800').
    stale_ids = [
        t.id
        for t in db.query(Trip).all()
        if t.departure < today_start
        or t.departure.weekday() >= 5
        or not TRIP_ID_PATTERN.match(t.id or "")
    ]
    if stale_ids:
        db.query(Trip).filter(Trip.id.in_(stale_ids)).delete(
            synchronize_session=False
        )
        db.commit()

    existing_ids = {row[0] for row in db.query(Trip.id).all()}

    new_trips: list[Trip] = []
    day = today
    while day <= end_day:
        new_trips.extend(_new_trips_for_day(day, existing_ids))
        day += timedelta(days=1)

    if new_trips:
        db.add_all(new_trips)
        db.commit()
    return len(new_trips)


if __name__ == "__main__":
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        inserted = ensure_schedule(db)
        print(f"Schedule ready. {inserted} trip(s) inserted.")
    finally:
        db.close()
