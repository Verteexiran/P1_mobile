"""Readiness snapshot persistence (Task A8).

Same layering as the other repositories: plain SQLAlchemy, no FastAPI, no
business rules. The service decides *what* a snapshot is; this module only
finds and stores rows.
"""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.derived import ReadinessResult


class ReadinessResultRepository:
    """Lookup/creation helpers for stored readiness snapshots."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def latest_for_user(self, user_id: int) -> ReadinessResult | None:
        """Return the newest stored snapshot for the user, or None."""
        return self.db.scalar(
            select(ReadinessResult)
            .where(ReadinessResult.user_id == user_id)
            .order_by(ReadinessResult.id.desc())
            .limit(1)
        )

    def get_by_fingerprint(self, user_id: int, fingerprint: str) -> ReadinessResult | None:
        """Return the snapshot stored for this content hash, or None.

        Scoped by user so one account can never read another's computation
        (ADR-0002), and used both for read-through reuse and for recovering
        from a concurrent duplicate insert.
        """
        return self.db.scalar(
            select(ReadinessResult).where(
                ReadinessResult.user_id == user_id,
                ReadinessResult.fingerprint == fingerprint,
            )
        )

    def create(self, **fields) -> ReadinessResult:
        """Create and flush a snapshot row (committed by the service)."""
        result = ReadinessResult(**fields)
        self.db.add(result)
        self.db.flush()
        return result
