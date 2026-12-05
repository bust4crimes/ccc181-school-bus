import enum
from datetime import date, datetime, timedelta
from sqlalchemy import (
    Column, Integer, String, DateTime, Enum, ForeignKey, func,
)
from sqlalchemy.orm import relationship
from app.database import Base
from app.schedule import label_for, shift_for


# Every trip occupies a 30-minute window starting at its scheduled departure.
TRIP_DURATION = timedelta(minutes=30)


class BookingStatus(str, enum.Enum):
    confirmed = "confirmed"
    cancelled = "cancelled"
    used = "used"


class Trip(Base):
    __tablename__ = "trips"

    id = Column(String(32), primary_key=True, index=True)
    from_location = Column(String(128), nullable=False)
    to_location = Column(String(128), nullable=False)
    departure = Column(DateTime, nullable=False, index=True)
    capacity = Column(Integer, default=30, nullable=False)
    booked = Column(Integer, default=0, nullable=False)

    bookings = relationship(
        "Booking", back_populates="trip", cascade="all, delete-orphan"
    )

    @property
    def spots_left(self) -> int:
        return max(self.capacity - self.booked, 0)

    @property
    def is_full(self) -> bool:
        return self.booked >= self.capacity

    @property
    def start_dt(self) -> datetime:
        """Exact start: the calendar date plus the scheduled departure time."""
        return self.departure

    @property
    def end_dt(self) -> datetime:
        """Exact end: the start plus the fixed 30-minute trip duration."""
        return self.start_dt + TRIP_DURATION

    @property
    def has_started(self) -> bool:
        return datetime.now() >= self.start_dt

    def has_started_at(self, now: datetime | None = None) -> bool:
        now = now or datetime.now()
        return now >= self.start_dt

    @property
    def has_ended(self) -> bool:
        return datetime.now() >= self.end_dt

    @property
    def is_ended(self) -> bool:
        """Alias for has_ended so nested ORM validation exposes both flags."""
        return self.has_ended

    def has_ended_at(self, now: datetime | None = None) -> bool:
        now = now or datetime.now()
        return now >= self.end_dt

    # -- Default Mon-Fri schedule info (computed, not stored) ---------------
    # These let Pydantic validate TripOut (incl. nested in BookingOut) straight
    # from the ORM object via from_attributes=True.

    @property
    def date(self) -> "date":
        return self.departure.date()

    @property
    def shift(self) -> str:
        return shift_for(self.departure)

    @property
    def label(self) -> str:
        return label_for(self.departure)

    @property
    def time(self) -> str:
        return self.departure.strftime("%H:%M")


class Booking(Base):
    __tablename__ = "bookings"

    id = Column(Integer, primary_key=True, autoincrement=True)
    reference = Column(String(64), unique=True, index=True, nullable=False)
    trip_id = Column(
        String(32), ForeignKey("trips.id", ondelete="CASCADE"),
        nullable=False, index=True,
    )
    student_name = Column(String(128), nullable=False)
    student_id = Column(String(64), nullable=False)
    status = Column(Enum(BookingStatus), default=BookingStatus.confirmed, nullable=False)
    created_at = Column(DateTime, server_default=func.now(), nullable=False)

    trip = relationship("Trip", back_populates="bookings")


class Student(Base):
    """A passwordless student account keyed by the school-issued student ID.

    Names are stored separately so a student can be recognized by their
    Student ID plus first/last name. Bookings still keep the combined
    ``student_name`` column for backward compatibility with older clients and
    the staff scanner.
    """

    __tablename__ = "students"

    id = Column(Integer, primary_key=True, autoincrement=True)
    student_id = Column(String(64), unique=True, index=True, nullable=False)
    first_name = Column(String(128), nullable=False)
    last_name = Column(String(128), nullable=False)
    created_at = Column(DateTime, server_default=func.now(), nullable=False)

    @property
    def full_name(self) -> str:
        return f"{self.first_name} {self.last_name}".strip()
