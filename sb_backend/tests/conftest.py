"""Pytest fixtures for the sb_backend API tests.

Uses an in-memory SQLite database so tests run without a live MySQL server.
The FastAPI dependency (get_db) is overridden to use the SQLite session.
"""

from datetime import datetime

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.main import app
from app.models import Trip
from app.schedule import CAPACITY


@pytest.fixture()
def db_session():
    """An in-memory SQLite session with the schema created once."""
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(bind=engine)
    TestingSessionLocal = sessionmaker(
        autocommit=False, autoflush=False, bind=engine
    )
    session = TestingSessionLocal()
    try:
        yield session
    finally:
        session.close()
        engine.dispose()


@pytest.fixture()
def client(db_session):
    """TestClient with get_db overridden to use the in-memory SQLite session."""

    def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db
    # Plain TestClient: do not enter the lifespan context, so startup seeding
    # never touches the real (MySQL) engine. Tests use the SQLite session only.
    client = TestClient(app)
    try:
        yield client
    finally:
        app.dependency_overrides.clear()


@pytest.fixture()
def future_weekday_trip(db_session) -> Trip:
    """A seeded, future weekday trip used by booking tests.

    Uses 2030-01-02 (a Wednesday, weekday() == 2) so it is always a future
    weekday regardless of when the tests run.
    """
    trip = Trip(
        id="20300102-M1-0800",
        from_location="MSU-TCTO Sanga-Sanga",
        to_location="MSU-ILS Tubig Mampallam",
        departure=datetime(2030, 1, 2, 8, 0),
        capacity=CAPACITY,
        booked=0,
    )
    db_session.add(trip)
    db_session.commit()
    return trip
