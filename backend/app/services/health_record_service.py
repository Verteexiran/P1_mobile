"""Health record application service (API -> service -> repository).

Task A6: source-agnostic ingestion and reads over the canonical HealthRecord.

- the model carries no vendor logic — Health Connect, HealthKit, manual
  entry, and future integrations all reduce to (source_key, source_record_id,
  device_id, measured_at); the backend never branches on a vendor;
- validation is technical only (shapes, finiteness, required value); a
  technically valid but medically unusual measurement is stored as-is;
- duplicates are deterministic and source-aware: the same (user, metric,
  measured time, source, vendor id) tuple returns the stored row instead of
  inserting again — equal values alone never dedup;
- provenance records how a row arrived (ingestion timestamp is created_at).
"""

from __future__ import annotations

from datetime import UTC, datetime
from typing import Any

from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.errors import ApiException
from app.models.health import HealthProvenance, HealthRecord
from app.models.user import User
from app.repositories.device_repository import DeviceRepository
from app.repositories.health_record_repository import HealthRecordRepository
from app.repositories.health_source_repository import HealthSourceRepository
from app.schemas.common import PageMeta
from app.schemas.health_record import HealthRecordListResponse, HealthRecordRead

DEFAULT_SOURCE_KEY = "manual"

# Display names used when a source key arrives that no migration seeded yet
# (e.g. a test-only or future integration): the key itself is the contract,
# the name is only cosmetic.
_FALLBACK_DISPLAY_NAMES = {
    "manual": "Manual entry",
    "apple_health": "Apple Health",
    "google_fit": "Google Fit",
}


def _utcnow() -> datetime:
    return datetime.now(UTC)


class HealthRecordService:
    """Validate-free A2 ingestion/query facade over the record repository."""

    def __init__(self, db: Session) -> None:
        self.db = db
        self.records = HealthRecordRepository(db)
        self.sources = HealthSourceRepository(db)
        self.devices = DeviceRepository(db)

    def log_measurement(
        self,
        *,
        user_id: int,
        metric_type: str,
        measured_at: datetime,
        value_num: float | None = None,
        value_num_secondary: float | None = None,
        value_text: str | None = None,
        unit: str | None = None,
        source_id: int | None = None,
        device_id: int | None = None,
        source_record_id: str | None = None,
        extra: dict[str, Any] | None = None,
    ) -> HealthRecord:
        """Persist one canonical measurement and return it."""
        return self.records.create(
            user_id=user_id,
            metric_type=metric_type,
            measured_at=measured_at,
            value_num=value_num,
            value_num_secondary=value_num_secondary,
            value_text=value_text,
            unit=unit,
            source_id=source_id,
            device_id=device_id,
            source_record_id=source_record_id,
            extra=extra,
        )

    def history(
        self,
        *,
        user_id: int,
        metric_type: str | None = None,
        start: datetime | None = None,
        end: datetime | None = None,
        limit: int = 500,
    ) -> list[HealthRecord]:
        """Return measurements ordered by measured time then id."""
        return self.records.list_for_user(
            user_id, metric_type=metric_type, start=start, end=end, limit=limit
        )

    # --- Task A6 API -------------------------------------------------------

    def create_record(
        self,
        *,
        user_id: int,
        metric_type: str,
        measured_at: datetime,
        value_num: float | None = None,
        value_num_secondary: float | None = None,
        value_text: str | None = None,
        unit: str | None = None,
        source_key: str | None = None,
        device_id: int | None = None,
        source_record_id: str | None = None,
        client_record_id: str | None = None,
        extra: dict[str, Any] | None = None,
    ) -> tuple[HealthRecord, bool]:
        """Store one measurement; return (record, created).

        ``created`` is False when the dedup tuple matched an existing row —
        the re-post is idempotent, not an error. Every write is scoped to the
        token's user (ADR-0002): a foreign device_id is rejected.
        ``client_record_id`` (sync uploads only, Task A7) is persisted verbatim
        and unique per user.
        """
        user = self.db.get(User, user_id)
        if user is None:
            raise ApiException(
                401, "unauthorized", "Account for this access token no longer exists."
            )
        source = self._resolve_source(source_key)
        device = self._resolve_device(device_id, user_id)
        measured = self._normalize_measured_at(measured_at)

        existing = self.records.find_duplicate(
            user_id=user_id,
            metric_type=metric_type,
            measured_at=measured,
            source_id=source.id,
            source_record_id=source_record_id,
        )
        if existing is not None:
            return existing, False
        try:
            record = self.records.create(
                user_id=user_id,
                metric_type=metric_type,
                measured_at=measured,
                value_num=value_num,
                value_num_secondary=value_num_secondary,
                value_text=value_text,
                unit=unit,
                source_id=source.id,
                device_id=device.id if device else None,
                source_record_id=source_record_id,
                client_record_id=client_record_id,
                extra=extra,
            )
            self.db.flush()
        except IntegrityError as exc:
            # A concurrent insert won the race: return the winner (idempotent).
            self.db.rollback()
            existing = self.records.find_duplicate(
                user_id=user_id,
                metric_type=metric_type,
                measured_at=measured,
                source_id=source.id,
                source_record_id=source_record_id,
            )
            if existing is None:  # pragma: no cover - defensive, key did not collide
                raise exc
            return existing, False
        self._provenance(
            record,
            "ingested",
            f"source={source.key} "
            f"device={device.id if device else None} "
            f"source_record_id={source_record_id}",
        )
        self.db.commit()
        self.db.refresh(record)
        return record, True

    def get_record(self, *, user_id: int, record_id: int) -> HealthRecord:
        """Return one record of the caller; others' rows read as not found."""
        record = self.records.get_for_user(record_id, user_id)
        if record is None:
            raise ApiException(404, "not_found", "Health record not found.")
        return record

    def list_records(
        self,
        *,
        user_id: int,
        metric_type: str | None = None,
        source_key: str | None = None,
        device_id: int | None = None,
        start: datetime | None = None,
        end: datetime | None = None,
        limit: int = 100,
        offset: int = 0,
    ) -> HealthRecordListResponse:
        """Return one bounded page of the caller's records (never unbounded)."""
        if self.db.get(User, user_id) is None:
            raise ApiException(
                401, "unauthorized", "Account for this access token no longer exists."
            )
        if start is not None and end is not None and start > end:
            raise ApiException(422, "validation_error", "start must not be after end.")
        total = self.records.count_for_user(
            user_id,
            metric_type=metric_type,
            source_key=source_key,
            device_id=device_id,
            start=start,
            end=end,
        )
        items = self.records.list_for_user(
            user_id,
            metric_type=metric_type,
            source_key=source_key,
            device_id=device_id,
            start=start,
            end=end,
            limit=limit,
            offset=offset,
        )
        return HealthRecordListResponse(
            items=[HealthRecordRead.model_validate(row) for row in items],
            page=PageMeta(
                limit=limit,
                offset=offset,
                has_more=offset + len(items) < total,
                total=total,
            ),
        )

    def _resolve_source(self, source_key: str | None):
        """Map the stable source key to its row (defaulting to manual)."""
        key = (source_key or DEFAULT_SOURCE_KEY).strip() or DEFAULT_SOURCE_KEY
        source = self.sources.get_by_key(key)
        if source is None:
            display = _FALLBACK_DISPLAY_NAMES.get(key, key.replace("_", " ").title())
            source = self.sources.get_or_create(key, display)
            self.db.flush()
        return source

    def _resolve_device(self, device_id: int | None, user_id: int):
        """Return the caller's device; a foreign id is rejected (422)."""
        if device_id is None:
            return None
        device = self.devices.get(device_id)
        if device is None or device.user_id != user_id:
            raise ApiException(422, "validation_error", "Unknown device_id.")
        return device

    @staticmethod
    def _normalize_measured_at(measured_at: datetime) -> datetime:
        """Store measured_at as naive UTC (SQLite has no tz-aware storage)."""
        if measured_at.tzinfo is None:
            return measured_at
        return measured_at.astimezone(UTC).replace(tzinfo=None)

    def _provenance(self, record: HealthRecord, event: str, detail: str) -> None:
        self.db.add(HealthProvenance(record_id=record.id, event=event, detail=detail))
        self.db.flush()
