"""SQLite engine, session, and declarative base (foundation only)."""

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

from app.core.config import settings


class Base(DeclarativeBase):
    """Declarative base for future ORM models. No tables are defined yet."""


connect_args = {"check_same_thread": False} if settings.database_url.startswith("sqlite") else {}
engine = create_engine(settings.database_url, connect_args=connect_args, future=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False, future=True)


def get_db():
    """Yield a database session (dependency placeholder for later tasks)."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
