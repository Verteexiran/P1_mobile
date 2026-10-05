"""Health record persistence helpers (canonical query surface)."""

from datetime import datetime

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.health import HealthRecord


class HealthRecordRepository:
    """CRUD + query helpers for canonical health records."""

    def __init__(self, db: Session) -> None:
        self.db = db

    def create(self, **fields) -> HealthRecord:
        """Create and flush a health record row."""
        record = HealthRecord(**fields)
        self.db.add(record)
        self.db.flush()
        return record

    def get_for_user(self, record_id: int, user_id: int) -> HealthRecord | None:
        """Return one record only when it belongs to the user (else None)."""
        return self.db.scalar(
            select(HealthRecord).where(
                HealthRecord.id == record_id, HealthRecord.user_id == user_id
            )
        )

    def count_for_user(
        self,
        user_id: int,
        metric_type: str | None = None,
        source_key: str | None = None,
        device_id: int | None = None,
        start: datetime | None = None,
        end: datetime | None = None,
    ) -> int:
        """Count the rows a filtered list would return (bounded COUNT query)."""
        stmt = self._filtered(user_id, metric_type, source_key, device_id, start, end)
        return self.db.scalar(select(func.count()).select_from(stmt.subquery())) or 0

    def list_for_user(
        self,
        user_id: int,
        metric_type: str | None = None,
        source_key: str | None = None,
        device_id: int | None = None,
        start: datetime | None = None,
        end: datetime | None = None,
        limit: int = 100,
        offset: int = 0,
    ) -> list[HealthRecord]:
        """Return one bounded page ordered by measured time then id.

        ``limit``/``offset`` always apply, so history can never be loaded
        unbounded (ADR-0005).
        """
        stmt = self._filtered(user_id, metric_type, source_key, device_id, start, end)
        stmt = stmt.order_by(HealthRecord.measured_at, HealthRecord.id)
        stmt = stmt.limit(limit).offset(offset)
        return list(self.db.scalars(stmt).all())

    def find_duplicate(
        self,
        *,
        user_id: int,
        metric_type: str,
        measured_at: datetime,
        source_id: int | None,
        source_record_id: str | None,
    ) -> HealthRecord | None:
        """Return the existing row for the dedup key (or None).

        The dedup tuple is (user, metric, measured time, source, vendor id) —
        the two values are deliberately NOT part of it, so equal readings stay
        distinct records.
        """
        stmt = select(HealthRecord).where(
            HealthRecord.user_id == user_id,
            HealthRecord.metric_type == metric_type,
            HealthRecord.measured_at == measured_at,
            HealthRecord.source_id == source_id,
        )
        if source_record_id is None:
            stmt = stmt.where(HealthRecord.source_record_id.is_(None))
        else:
            stmt = stmt.where(HealthRecord.source_record_id == source_record_id)
        return self.db.scalar(stmt)

    def find_by_client_record_id(self, user_id: int, client_record_id: str) -> HealthRecord | None:
        """Return the row a sync upload stored under this client id (or None).

        ``client_record_id`` is unique per user (Task A7): the same client row
        id is stored at most once, no matter how often the batch is retried.
        """
        return self.db.scalar(
            select(HealthRecord).where(
                HealthRecord.user_id == user_id,
                HealthRecord.client_record_id == client_record_id,
            )
        )

    def list_metric_samples(
        self,
        user_id: int,
        *,
        metric_type: str,
        start: datetime,
        end_exclusive: datetime,
        limit: int,
    ) -> list[HealthRecord]:
        """Numeric measurements of one metric in a half-open window (Task A8).

        Only rows that carry a ``value_num`` are returned: aggregates and
        baselines are numeric calculations, so non-numeric readings (notes,
        text-only values) never enter them. ``limit`` is always applied, so a
        caller can detect overflow instead of computing on a silent subset.
        """
        stmt = (
            select(HealthRecord)
            .where(
                HealthRecord.user_id == user_id,
                HealthRecord.metric_type == metric_type,
                HealthRecord.value_num.is_not(None),
                HealthRecord.measured_at >= start,
                HealthRecord.measured_at < end_exclusive,
            )
            .order_by(HealthRecord.measured_at, HealthRecord.id)
            .limit(limit)
        )
        return list(self.db.scalars(stmt).all())

    def list_window(
        self,
        user_id: int,
        *,
        start: datetime,
        end_exclusive: datetime,
        limit: int,
    ) -> list[HealthRecord]:
        """Every record of the caller in a half-open window, ordered (Task A8).

        Used by window aggregates that must count non-numeric rows too (a
        summary's ``record_count``/``count``), still bounded by ``limit``.
        """
        stmt = (
            select(HealthRecord)
            .where(
                HealthRecord.user_id == user_id,
                HealthRecord.measured_at >= start,
                HealthRecord.measured_at < end_exclusive,
            )
            .order_by(HealthRecord.measured_at, HealthRecord.id)
            .limit(limit)
        )
        return list(self.db.scalars(stmt).all())

    def _filtered(
        self,
        user_id: int,
        metric_type: str | None,
        source_key: str | None,
        device_id: int | None,
        start: datetime | None,
        end: datetime | None,
    ):
        """Base statement every read path shares (ownership always first)."""
        from app.models.health import HealthSource

        stmt = select(HealthRecord).where(HealthRecord.user_id == user_id)
        if metric_type is not None:
            stmt = stmt.where(HealthRecord.metric_type == metric_type)
        if source_key is not None:
            stmt = stmt.join(HealthSource, HealthRecord.source_id == HealthSource.id).where(
                HealthSource.key == source_key
            )
        if device_id is not None:
            stmt = stmt.where(HealthRecord.device_id == device_id)
        if start is not None:
            stmt = stmt.where(HealthRecord.measured_at >= start)
        if end is not None:
            stmt = stmt.where(HealthRecord.measured_at <= end)
        return stmt

    def get(self, record_id: int) -> HealthRecord | None:
        """Return a record by primary key or None."""
        return self.db.get(HealthRecord, record_id)

    def delete(self, record: HealthRecord) -> None:
        """Delete a record (cascades to provenance rows)."""
        self.db.delete(record)
        self.db.flush()
