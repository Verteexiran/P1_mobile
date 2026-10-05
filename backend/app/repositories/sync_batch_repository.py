"""Sync batch persistence: batch-level idempotency + stored upload results."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.health import SyncBatch


class SyncBatchRepository:
    """Lookup/creation helpers for processed upload batches (Task A7)."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def get_for_user(self, user_id: int, client_id: str) -> SyncBatch | None:
        """Return the stored batch for (user, client_id) or None.

        Scoping by user keeps batch replay per-account: two users may reuse
        the same client_id without seeing each other's results (ADR-0002).
        """
        return self.db.scalar(
            select(SyncBatch).where(SyncBatch.user_id == user_id, SyncBatch.client_id == client_id)
        )

    def create(self, **fields) -> SyncBatch:
        """Create and flush a batch metadata row (committed by the service)."""
        batch = SyncBatch(**fields)
        self.db.add(batch)
        self.db.flush()
        return batch
