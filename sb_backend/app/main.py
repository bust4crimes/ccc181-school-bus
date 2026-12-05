from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.database import Base, SessionLocal, engine
from app.routers import bookings, staff, students, trips
from app.seed import ensure_schedule


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: ensure tables exist (dev convenience). In production run sql/schema.sql manually.
    Base.metadata.create_all(bind=engine)
    # Generate the default Mon-Fri schedule for active/upcoming weekdays.
    # Idempotent: keeps existing schedule trips, purges stale/legacy/weekend ones.
    db = SessionLocal()
    try:
        inserted = ensure_schedule(db)
        if inserted:
            print(f"Seeded default Mon-Fri schedule: {inserted} new trip(s).")
    finally:
        db.close()
    yield


app = FastAPI(
    title="School Bus App Backend",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials="*" not in settings.cors_origins,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(trips.router)
app.include_router(bookings.router)
app.include_router(staff.router)
app.include_router(students.router)


@app.get("/health")
def health():
    return {"status": "ok"}
