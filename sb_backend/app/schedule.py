"""Default recurring Monday-Friday bus schedule.

The baseline repeats every weekday: 11 trips per day (5 morning, 6 afternoon),
30 booking spots per trip, with a 15-minute boarding/turnaround gap between
trips. Both shifts start at MSU-TCTO Sanga-Sanga and alternate direction with
MSU-ILS Tubig Mampallam. There are no trips on Saturday or Sunday.
"""

import re
from datetime import datetime, time
from typing import NamedTuple


SANGA_SANGA = "MSU-TCTO Sanga-Sanga"
MAMPALLAM = "MSU-ILS Tubig Mampallam"

CAPACITY = 30


class TripTemplate(NamedTuple):
    label: str              # 'M1'..'M5', 'A1'..'A6'
    from_location: str
    to_location: str
    departure_time: time
    shift: str              # 'morning' | 'afternoon'


# Morning 8:00 AM - 11:30 AM, afternoon 1:30 PM - 5:30 PM. Each trip runs 30
# minutes except the last afternoon trip (A6, 17:15-17:30, 15 minutes).
TRIP_TEMPLATES: list[TripTemplate] = [
    TripTemplate("M1", SANGA_SANGA, MAMPALLAM, time(8, 0), "morning"),
    TripTemplate("M2", MAMPALLAM, SANGA_SANGA, time(8, 45), "morning"),
    TripTemplate("M3", SANGA_SANGA, MAMPALLAM, time(9, 30), "morning"),
    TripTemplate("M4", MAMPALLAM, SANGA_SANGA, time(10, 15), "morning"),
    TripTemplate("M5", SANGA_SANGA, MAMPALLAM, time(11, 0), "morning"),
    TripTemplate("A1", SANGA_SANGA, MAMPALLAM, time(13, 30), "afternoon"),
    TripTemplate("A2", MAMPALLAM, SANGA_SANGA, time(14, 15), "afternoon"),
    TripTemplate("A3", SANGA_SANGA, MAMPALLAM, time(15, 0), "afternoon"),
    TripTemplate("A4", MAMPALLAM, SANGA_SANGA, time(15, 45), "afternoon"),
    TripTemplate("A5", SANGA_SANGA, MAMPALLAM, time(16, 30), "afternoon"),
    TripTemplate("A6", MAMPALLAM, SANGA_SANGA, time(17, 15), "afternoon"),
]

LABEL_BY_TIME = {t.departure_time.strftime("%H:%M"): t.label for t in TRIP_TEMPLATES}

# Trip ids are unique per day: {YYYYMMDD}-{LABEL}-{HHMM}, e.g. 20261201-M1-0800.
TRIP_ID_PATTERN = re.compile(r"^\d{8}-[MA]\d-\d{4}$")


def trip_id_for(day, label: str, departure_time: time) -> str:
    return f"{day:%Y%m%d}-{label}-{departure_time:%H%M}"


def label_for(departure: datetime) -> str:
    """Trip label (M1..A6) derived from the departure time."""
    return LABEL_BY_TIME.get(departure.strftime("%H:%M"), "")


def shift_for(departure: datetime) -> str:
    """'morning' for 8:00-11:30 departures, 'afternoon' for 13:30-17:30."""
    return "afternoon" if departure.hour >= 12 else "morning"
