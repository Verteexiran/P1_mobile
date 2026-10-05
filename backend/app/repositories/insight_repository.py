"""Insight persistence (Task A9).

`insights` is an A2 storage-only table. Task A9 gives it one writer: an
AI-generated analysis answer that passed the strict-output gate. The stored row
always records which model produced the text (``payload``), so a stored insight
can never be mistaken for a deterministic A8 observation.
"""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.derived import Insight


class InsightRepository:
    """Lookup/creation helpers for stored insights."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def create(self, **fields) -> Insight:
        """Create and flush an insight row (committed by the service)."""
        insight = Insight(**fields)
        self.db.add(insight)
        self.db.flush()
        return insight

    def get_for_user(self, insight_id: int, user_id: int) -> Insight | None:
        """Return one insight only when the caller owns it, else ``None``."""
        return self.db.scalar(
            select(Insight).where(Insight.id == insight_id, Insight.user_id == user_id)
        )

    def list_for_user(self, user_id: int, limit: int = 20) -> list[Insight]:
        """Most recent insights for the user, newest first (bounded)."""
        return list(
            self.db.scalars(
                select(Insight)
                .where(Insight.user_id == user_id)
                .order_by(Insight.id.desc())
                .limit(limit)
            ).all()
        )
