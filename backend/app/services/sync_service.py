"""Synchronization application service (Task A7).

Implements the backend half of the local-first boundary (ADR-0003) without
inventing a cloud-sync strategy: explicit, retry-safe batches over the frozen
A3 contract.

- **Layered idempotency:** a retried ``client_id`` replays the stored batch
  result (``sync_batches``), a ``client_record_id`` is stored at most once per
  user (unique index), and the A6 dedup tuple catches equal measurements that
  arrive under new client ids — retrying a request can never multiply records.
- **Explicit outcomes:** every record ends as accepted, duplicated, rejected
  (bad record), or failed (server-side error) — nothing is silently dropped.
- **Two opaque cursors (ADR-0005):** the upload watermark lives in
  ``sync_states`` (returned as ``next_cursor``, reported by ``/sync/status``);
  the download watermark is echoed by ``/sync/changes`` and stored by the
  client. The axes never mix: an upload cursor passed to ``/sync/changes`` is
  a 422, so a client can never skip undelivered cross-device records.
- **Interruption recovery:** each accepted record commits on its own; the
  batch metadata row commits last. A crash mid-batch leaves a durable prefix
  that the retry reclassifies as duplicates — never as double rows.
- **Security:** identity only from the token (ADR-0002), every query scoped to
  the caller, no payload field carries ownership, and logs never carry values
  (counts only).
"""

from __future__ import annotations

import logging
import math
from datetime import UTC, datetime

from sqlalchemy import and_, or_, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.errors import ApiException
from app.models.health import HealthRecord, HealthSource
from app.models.user import User
from app.repositories.device_repository import DeviceRepository
from app.repositories.health_record_repository import HealthRecordRepository
from app.repositories.health_source_repository import KNOWN_SOURCES, HealthSourceRepository
from app.repositories.sync_batch_repository import SyncBatchRepository
from app.repositories.sync_state_repository import SyncStateRepository
from app.schemas.health_record import HealthRecordRead
from app.schemas.sync import (
    MAX_SYNC_BATCH,
    SyncChangeItem,
    SyncChangesResponse,
    SyncFailedItem,
    SyncRecordInput,
    SyncRejectedItem,
    SyncSourceStatus,
    SyncStatusResponse,
    SyncUploadRequest,
    SyncUploadResponse,
)
from app.services.health_record_service import HealthRecordService

logger = logging.getLogger(__name__)

_KNOWN_DISPLAY_NAMES = dict(KNOWN_SOURCES)

_CURSOR_HINT = "Malformed sync cursor: pass back the next_cursor from GET /sync/changes."


def _utcnow() -> datetime:
    return datetime.now(UTC)


def _naive_utc(value: datetime) -> datetime:
    """Normalize to naive UTC (SQLite stores wall time only)."""
    if value.tzinfo is None:
        return value
    return value.astimezone(UTC).replace(tzinfo=None)


def _trim(value: str | None) -> str | None:
    return value.strip() or None if value is not None else None


def _change_cursor(record: HealthRecord) -> str:
    """Opaque download cursor: naive-UTC watermark + row-id tie-breaker."""
    return f"{_naive_utc(record.updated_at).isoformat()}|{record.id}"


def _beyond(model: type[HealthRecord], stamp: datetime, record_id: int):
    """``(updated_at, id) > (stamp, record_id)`` without row-value syntax.

    Expressed as OR/AND so it runs on every SQLite build (row values need
    3.15+ and some dialects misreport them), with identical semantics:
    strictly after the watermark, id breaking ties inside one timestamp.
    """
    return or_(model.updated_at > stamp, and_(model.updated_at == stamp, model.id > record_id))


def _parse_since(since: str | None) -> tuple[datetime, int] | None:
    """Parse a client-echoed download cursor; None means first pull.

    Only cursors minted by ``/sync/changes`` parse (``timestamp|id`` format).
    Anything else — including an upload watermark — is a 422: mixing the axes
    could silently skip undelivered cross-device records.
    """
    if since is None or since == "":
        return None
    timestamp_text, separator, record_id_text = since.partition("|")
    try:
        if not separator:
            raise ValueError("missing | separator")
        watermark = datetime.fromisoformat(timestamp_text)
        record_id = int(record_id_text)
    except ValueError as exc:
        raise ApiException(422, "validation_error", _CURSOR_HINT) from exc
    return _naive_utc(watermark), record_id


def _invalid_record(item: SyncRecordInput) -> SyncRejectedItem | None:
    """Technical-only validation; None means the record may be stored."""
    if not item.metric_type.strip():
        return SyncRejectedItem(
            client_record_id=item.client_record_id,
            code="invalid_metric",
            message="metric_type must not be blank.",
        )
    for value in (item.value_num, item.value_num_secondary):
        if value is not None and not math.isfinite(value):
            return SyncRejectedItem(
                client_record_id=item.client_record_id,
                code="invalid_value",
                message="Numeric values must be finite numbers.",
            )
    if item.value_num is None and item.value_num_secondary is None and not _trim(item.value_text):
        return SyncRejectedItem(
            client_record_id=item.client_record_id,
            code="invalid_value",
            message="At least one of value_num, value_num_secondary, value_text is required.",
        )
    if item.metric_type == "steps":
        if (
            item.value_num is None
            or isinstance(item.value_num, bool)
            or not float(item.value_num).is_integer()
        ):
            return SyncRejectedItem(
                client_record_id=item.client_record_id,
                code="invalid_value",
                message="steps requires an integer value_num.",
            )
        if item.value_num < 0 or item.value_num > 100000:
            return SyncRejectedItem(
                client_record_id=item.client_record_id,
                code="invalid_value",
                message="steps value_num must be between 0 and 100000.",
            )
    elif item.metric_type == "sleep":
        if item.value_num is None or isinstance(item.value_num, bool):
            return SyncRejectedItem(
                client_record_id=item.client_record_id,
                code="invalid_value",
                message="sleep requires a numeric value_num.",
            )
        if item.value_num <= 0 or item.value_num > 1440:
            return SyncRejectedItem(
                client_record_id=item.client_record_id,
                code="invalid_value",
                message="sleep value_num must be between 0 and 1440 minutes.",
            )
    return None


def _matches(stored: HealthRecord, item: SyncRecordInput) -> bool:
    """Does the stored row carry exactly this record's measurement content?

    Applied when a ``client_record_id`` collides: identical content counts as
    a duplicate (safe to consider synced); different content is rejected so
    conflicting data is never silently dropped. ``extra`` (vendor leftovers)
    is ignored — it never changes the measurement itself.
    """
    return (
        stored.metric_type == item.metric_type.strip()
        and _naive_utc(stored.measured_at) == _naive_utc(item.measured_at)
        and stored.value_num == item.value_num
        and stored.value_num_secondary == item.value_num_secondary
        and stored.value_text == _trim(item.value_text)
        and stored.unit == _trim(item.unit)
        and stored.source_record_id == _trim(item.source_record_id)
    )


class SyncService:
    """Status, explicit batch upload, and incremental download."""

    def __init__(self, db: Session) -> None:
        self.db = db
        self.records = HealthRecordRepository(db)
        self.sources = HealthSourceRepository(db)
        self.devices = DeviceRepository(db)
        self.batches = SyncBatchRepository(db)
        self.states = SyncStateRepository(db)
        self.health = HealthRecordService(db)

    def _require_user(self, user_id: int) -> None:
        if self.db.get(User, user_id) is None:
            raise ApiException(
                401, "unauthorized", "Account for this access token no longer exists."
            )

    def _resolve_source(self, source_key: str) -> HealthSource | None:
        """Registered sources only: sync never invents vocabulary client-side.

        Seeded keys (``KNOWN_SOURCES``) are created on first use so fresh
        databases and tests behave alike; other keys are accepted only when
        the server already registered them. Unregistered keys become
        ``unknown_source`` rejections instead of junk rows.
        """
        key = source_key.strip()
        if not key:
            return None
        source = self.sources.get_by_key(key)
        if source is not None:
            return source
        display = _KNOWN_DISPLAY_NAMES.get(key)
        if display is None:
            return None
        source = self.sources.get_or_create(key, display)
        self.db.flush()
        return source

    # --- GET /sync/status --------------------------------------------------

    def status(self, *, user_id: int) -> SyncStatusResponse:
        """Server time, upload limits, and this user's per-source watermarks."""
        self._require_user(user_id)
        rows = self.states.list_for_user(user_id)
        return SyncStatusResponse(
            server_time=_utcnow(),
            max_batch_size=MAX_SYNC_BATCH,
            sources=[
                SyncSourceStatus(
                    source_key=key,
                    cursor=state.cursor,
                    last_sync_at=state.updated_at,
                )
                for state, key in rows
            ],
        )

    # --- POST /sync/upload -------------------------------------------------

    def upload(self, *, user_id: int, payload: SyncUploadRequest) -> SyncUploadResponse:
        """Process one batch with layered idempotency (never double-stores)."""
        self._require_user(user_id)
        now = _utcnow()
        replay = self.batches.get_for_user(user_id, payload.client_id)
        if replay is not None:
            # The exact stored result: a retried request cannot tell that it
            # was retried (fresh server_time only).
            return SyncUploadResponse(
                client_id=payload.client_id,
                accepted=replay.accepted,
                duplicates=replay.duplicates,
                rejected=[SyncRejectedItem.model_validate(item) for item in replay.rejected],
                failed=[SyncFailedItem.model_validate(item) for item in replay.failed],
                next_cursor=replay.next_cursor,
                server_time=now,
            )

        device = None
        if payload.device_id is not None:
            device = self.devices.get(payload.device_id)
            if device is None or device.user_id != user_id:
                # Ownership is checked before anything is written: a foreign
                # device id fails the whole request, records stay untouched.
                raise ApiException(422, "validation_error", "Unknown device_id.")

        source = self._resolve_source(payload.source_key)
        accepted = 0
        duplicates = 0
        rejected: list[SyncRejectedItem] = []
        failed: list[SyncFailedItem] = []

        for item in payload.records:
            if source is None:
                rejected.append(
                    SyncRejectedItem(
                        client_record_id=item.client_record_id,
                        code="unknown_source",
                        message=(
                            "source_key is not registered on this server; "
                            "expected one of: manual, apple_health, google_fit."
                        ),
                    )
                )
                continue
            invalid = _invalid_record(item)
            if invalid is not None:
                rejected.append(invalid)
                continue
            existing = self.records.find_by_client_record_id(user_id, item.client_record_id)
            if existing is not None:
                if _matches(existing, item):
                    duplicates += 1
                else:
                    rejected.append(
                        SyncRejectedItem(
                            client_record_id=item.client_record_id,
                            code="duplicate",
                            message="client_record_id already stored with different data.",
                        )
                    )
                continue
            outcome = self._store(user_id, item, source.key, device)
            if outcome == "accepted":
                accepted += 1
            elif outcome == "duplicated":
                duplicates += 1
            elif outcome.startswith("duplicate:"):
                rejected.append(
                    SyncRejectedItem(
                        client_record_id=item.client_record_id,
                        code="duplicate",
                        message=outcome.partition(":")[2],
                    )
                )
            else:
                failed.append(
                    SyncFailedItem(
                        client_record_id=item.client_record_id,
                        message=(
                            "The record could not be stored; resending it unchanged may succeed."
                        ),
                    )
                )

        final_source = self._resolve_source(payload.source_key)
        source_id = final_source.id if final_source is not None else None
        next_cursor = None
        if accepted + duplicates > 0 and source_id is not None:
            next_cursor = now.isoformat()
            self.states.upsert(user_id, source_id, next_cursor, synced_at=now)
        # Batch metadata commits last: an interruption before this point
        # leaves no replay record, and the retry re-dedups the stored prefix.
        self.batches.create(
            user_id=user_id,
            source_id=source_id,
            client_id=payload.client_id,
            record_count=len(payload.records),
            accepted=accepted,
            duplicates=duplicates,
            rejected=[item.model_dump(mode="json") for item in rejected],
            failed=[item.model_dump(mode="json") for item in failed],
            next_cursor=next_cursor,
        )
        self.db.commit()
        logger.debug(
            "sync upload user_id=%s accepted=%s duplicates=%s rejected=%s failed=%s",
            user_id,
            accepted,
            duplicates,
            len(rejected),
            len(failed),
        )
        return SyncUploadResponse(
            client_id=payload.client_id,
            accepted=accepted,
            duplicates=duplicates,
            rejected=rejected,
            failed=failed,
            next_cursor=next_cursor,
            server_time=_utcnow(),
        )

    def _store(
        self,
        user_id: int,
        item: SyncRecordInput,
        source_key: str,
        device,
    ) -> str:
        """Store one validated record; classify the outcome.

        Returns ``accepted`` / ``duplicated`` / ``duplicate:<reason>`` /
        ``failed``. A server-side database error rolls back only this record's
        partial work — records stored earlier in the batch stay committed, so
        a later retry converges instead of starting over.
        """
        try:
            _record, created = self.health.create_record(
                user_id=user_id,
                metric_type=item.metric_type.strip(),
                measured_at=_naive_utc(item.measured_at),
                value_num=item.value_num,
                value_num_secondary=item.value_num_secondary,
                value_text=_trim(item.value_text),
                unit=_trim(item.unit),
                source_key=source_key,
                device_id=device.id if device else None,
                source_record_id=_trim(item.source_record_id),
                client_record_id=item.client_record_id,
                extra=item.extra,
            )
        except ApiException:
            raise
        except SQLAlchemyError:
            # Deliberately narrow: unexpected exception types still fail the
            # request loudly (500) instead of being miscounted.
            self.db.rollback()
            stored = self.records.find_by_client_record_id(user_id, item.client_record_id)
            if stored is None:
                return "failed"
            if _matches(stored, item):
                return "duplicated"
            return "duplicate:client_record_id already stored with different data."
        return "accepted" if created else "duplicated"

    # --- GET /sync/changes -------------------------------------------------

    def changes(self, *, user_id: int, since: str | None, limit: int) -> SyncChangesResponse:
        """One bounded page of server-side changes after the client's cursor.

        Ordered by ``(updated_at, id)`` so the watermark never skips or repeats
        a row; upserts make any repetition harmless. Only rows owned by the
        caller are ever returned (ADR-0002).
        """
        self._require_user(user_id)
        watermark = _parse_since(since)
        stmt = select(HealthRecord).where(HealthRecord.user_id == user_id)
        if watermark is not None:
            stmt = stmt.where(_beyond(HealthRecord, *watermark))
        stmt = stmt.order_by(HealthRecord.updated_at, HealthRecord.id).limit(limit)
        rows = list(self.db.scalars(stmt))
        changes = [
            SyncChangeItem(
                op="upsert",
                record_id=row.id,
                changed_at=row.updated_at,
                record=HealthRecordRead.model_validate(row),
            )
            for row in rows
        ]
        if rows:
            next_cursor = _change_cursor(rows[-1])
            has_more = False
            if len(rows) == limit:
                last_stamp = _naive_utc(rows[-1].updated_at)
                beyond = select(HealthRecord.id).where(
                    HealthRecord.user_id == user_id,
                    _beyond(HealthRecord, last_stamp, rows[-1].id),
                )
                has_more = self.db.scalar(beyond.limit(1)) is not None
        else:
            # Nothing new: echo the client's own cursor (never advance past
            # rows that were not returned — advancing could skip them forever).
            next_cursor = since or None
            has_more = False
        return SyncChangesResponse(
            changes=changes,
            next_cursor=next_cursor,
            has_more=has_more,
            server_time=_utcnow(),
        )
