"""Shared pytest fixtures: isolated SQLite database per test + API client."""

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

import app.models  # noqa: F401  (register tables)
from app.core.rate_limit import rate_limiter
from app.db.session import Base, get_db
from app.main import app
from app.services.otp_providers import clear_dev_providers


@pytest.fixture()
def db() -> Session:
    """Yield an isolated in-memory SQLite session with FK enforcement.

    StaticPool: one shared connection so the FastAPI worker thread and the
    test thread see the same database (API tests via ``client``).
    """
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
        future=True,
    )

    @event.listens_for(engine, "connect")
    def _fk_on(dbapi_connection, _record):  # pragma: no cover - sqlite pragma hook
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    Base.metadata.create_all(engine)
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False, future=True)
    session = factory()
    try:
        yield session
    finally:
        session.rollback()
        session.close()
        engine.dispose()


@pytest.fixture()
def client(db: Session):
    """TestClient wired to the isolated database (dependency override)."""

    def _override():
        yield db

    app.dependency_overrides[get_db] = _override
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


@pytest.fixture(autouse=True)
def _auth_state():
    """Reset in-memory auth state (rate limits + captured OTPs) per test."""
    rate_limiter.clear()
    clear_dev_providers()
    yield
    rate_limiter.clear()
    clear_dev_providers()
