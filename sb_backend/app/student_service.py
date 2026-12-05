"""Shared helpers for the passwordless students table."""

from sqlalchemy.orm import Session

from app.models import Student


def split_full_name(full_name: str) -> tuple[str, str]:
    """Split a combined display name into (first_name, last_name).

    The first whitespace-separated token becomes the first name and everything
    after it becomes the last name. This matches how legacy booking requests
    send a single combined ``student_name`` while the students table stores the
    parts separately. A single-token name yields an empty last name.
    """
    cleaned = " ".join((full_name or "").split())
    if not cleaned:
        return "", ""
    first, _, rest = cleaned.partition(" ")
    return first, rest.strip()


def ensure_student_for_booking(
    db: Session, student_id: str, full_name: str
) -> Student:
    """Return the students row for ``student_id``, creating it if missing.

    Booking creation predates the students table, so a booking may arrive for a
    student who has never called ``POST /students/login``. Keep the two tables
    consistent by creating a minimal students row from the combined name. The
    caller owns the transaction (no commit here).
    """
    student = (
        db.query(Student)
        .filter(Student.student_id == student_id)
        .first()
    )
    if student is not None:
        return student

    first_name, last_name = split_full_name(full_name)
    student = Student(
        student_id=student_id,
        first_name=first_name,
        last_name=last_name,
    )
    db.add(student)
    db.flush()
    return student
