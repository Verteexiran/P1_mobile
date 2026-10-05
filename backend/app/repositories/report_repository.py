"""Report repository: one row per (user, key), regenerated on re-request."""

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.derived import Report


class ReportRepository:
    """Lookup/upsert helpers for stored reports."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def get_for_user(self, report_id: int, user_id: int) -> Report | None:
        """Return one report only when the caller owns it, else None."""
        return self.db.scalar(
            select(Report).where(Report.id == report_id, Report.user_id == user_id)
        )

    def get_by_key(self, user_id: int, key: str) -> Report | None:
        """Return the stored report for (user, key) or None."""
        return self.db.scalar(select(Report).where(Report.user_id == user_id, Report.key == key))

    def count_for_user(self, user_id: int) -> int:
        """Count the reports a list page would page over."""
        return (
            self.db.scalar(
                select(func.count()).select_from(Report).where(Report.user_id == user_id)
            )
            or 0
        )

    def list_for_user(self, user_id: int, *, limit: int, offset: int) -> list[Report]:
        """Newest-first page of the caller's reports (bounded)."""
        return list(
            self.db.scalars(
                select(Report)
                .where(Report.user_id == user_id)
                .order_by(Report.id.desc())
                .limit(limit)
                .offset(offset)
            ).all()
        )

    def upsert(
        self,
        *,
        user_id: int,
        key: str,
        title: str,
        body: str | None,
        payload: dict | None,
    ) -> Report:
        """Create or regenerate the (user, key) row (committed by service)."""
        stored = self.get_by_key(user_id, key)
        if stored is None:
            stored = Report(
                user_id=user_id,
                key=key,
                title=title,
                body=body,
                payload=payload,
            )
            self.db.add(stored)
        else:
            stored.title = title
            stored.body = body
            stored.payload = payload
        self.db.flush()
        return stored
