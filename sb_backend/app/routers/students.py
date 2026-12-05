from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Student
from app.schemas import StudentLoginRequest, StudentOut, build_student_out

router = APIRouter(prefix="/students", tags=["students"])


@router.post("/login", response_model=StudentOut)
def login_student(payload: StudentLoginRequest, db: Session = Depends(get_db)):
    """Passwordless student login keyed by Student ID and name.

    * Unknown Student ID -> create the student and return it (``is_new`` true).
    * Known Student ID with matching first/last name (case-insensitive) ->
      return the existing student (``is_new`` false).
    * Known Student ID with a different name -> 409 Conflict so a student can
      never be silently logged in under another student's ID.
    """
    student = (
        db.query(Student)
        .filter(Student.student_id == payload.student_id)
        .first()
    )

    if student is not None:
        first_matches = (
            student.first_name.strip().casefold()
            == payload.first_name.casefold()
        )
        last_matches = (
            student.last_name.strip().casefold()
            == payload.last_name.casefold()
        )
        if not (first_matches and last_matches):
            raise HTTPException(
                status_code=409,
                detail=(
                    f"Student ID {payload.student_id} is already registered "
                    "under a different name. Please check your first and last "
                    "name and try again."
                ),
            )
        return build_student_out(student, is_new=False)

    student = Student(
        student_id=payload.student_id,
        first_name=payload.first_name,
        last_name=payload.last_name,
    )
    db.add(student)
    db.commit()
    db.refresh(student)
    return build_student_out(student, is_new=True)
