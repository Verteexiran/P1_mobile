"""Health source persistence helpers."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.health import HealthSource

# Canonical sources shipped by the A6 data migration — keys are stable strings
# the mobile apps may hard-code after first fetch; the display names are
# English (Farsi is mobile-UI only, never stored here).
KNOWN_SOURCES: tuple[tuple[str, str], ...] = (
    ("manual", "Manual entry"),
    ("apple_health", "Apple Health"),
    ("google_fit", "Google Fit"),
)


class HealthSourceRepository:
    """Lookup/creation helpers for health sources."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def get_or_create(self, key: str, display_name: str) -> HealthSource:
        """Return the source with `key`, creating it on first use."""
        existing = self.db.scalar(select(HealthSource).where(HealthSource.key == key))
        if existing is not None:
            return existing
        source = HealthSource(key=key, display_name=display_name)
        self.db.add(source)
        self.db.flush()
        return source

    def get_by_key(self, key: str) -> HealthSource | None:
        """Return a source by key or None."""
        return self.db.scalar(select(HealthSource).where(HealthSource.key == key))
