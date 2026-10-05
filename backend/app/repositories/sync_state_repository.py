"""Sync state persistence helpers."""

from datetime import datetime

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.health import HealthSource, SyncState


class SyncStateRepository:
    """Upsert/lookup helpers for per-user, per-source sync cursors."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def get(self, user_id: int, source_id: int) -> SyncState | None:
        """Return the sync row for a user/source pair or None."""
        return self.db.scalar(
            select(SyncState).where(SyncState.user_id == user_id, SyncState.source_id == source_id)
        )

    def list_for_user(self, user_id: int) -> list[tuple[SyncState, str]]:
        """Return (sync row, source key) for every source the user synced."""
        stmt = (
            select(SyncState, HealthSource.key)
            .join(HealthSource, SyncState.source_id == HealthSource.id)
            .where(SyncState.user_id == user_id)
            .order_by(HealthSource.key)
        )
        return list(self.db.execute(stmt).all())

    def upsert(
        self,
        user_id: int,
        source_id: int,
        cursor: str | None,
        synced_at: datetime | None = None,
    ) -> SyncState:
        """Create or update the sync cursor for a user/source pair.

        ``synced_at`` refreshes ``updated_at`` even when the cursor value is
        unchanged, so ``last_sync_at`` always reports the latest upload that
        touched this source.
        """
        state = self.get(user_id, source_id)
        if state is None:
            state = SyncState(user_id=user_id, source_id=source_id, cursor=cursor)
            self.db.add(state)
        else:
            state.cursor = cursor
            if synced_at is not None:
                state.updated_at = synced_at
        self.db.flush()
        return state
