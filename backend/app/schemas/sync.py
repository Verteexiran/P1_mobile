"""Synchronization contract: status, explicit upload, incremental download.

Task A7 implements these handlers. ``SyncUploadResponse.failed`` was added
additively (never present in A3): validation problems belong to ``rejected``,
server-side storage problems to ``failed`` — both are explicit, never silent.
"""

from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, Field, field_validator

from app.schemas.health_record import HealthRecordRead

MAX_SYNC_BATCH = 500


class SyncSourceStatus(BaseModel):
    """Per-source cursor stored on the server for one user."""

    source_key: str
    cursor: str | None = Field(default=None, description="Opaque incremental sync cursor.")
    last_sync_at: datetime | None = None


class SyncStatusResponse(BaseModel):
    """What the app needs before deciding what to upload/download."""

    server_time: datetime
    max_batch_size: int = Field(
        default=MAX_SYNC_BATCH,
        description="Records accepted per upload request.",
    )
    sources: list[SyncSourceStatus]


class SyncRecordInput(BaseModel):
    """One measurement inside an upload batch (client ids make it idempotent)."""

    client_record_id: str = Field(
        min_length=1,
        max_length=64,
        description="Client-generated unique id; the same id is never stored twice.",
    )
    metric_type: str = Field(min_length=1, max_length=64)
    measured_at: datetime
    value_num: float | None = None
    value_num_secondary: float | None = None
    value_text: str | None = None
    unit: str | None = Field(default=None, max_length=32)
    source_record_id: str | None = Field(default=None, max_length=255)
    extra: dict[str, Any] | None = None

    @field_validator("value_num", "value_num_secondary", mode="before")
    @classmethod
    def _reject_boolean_values(cls, value: Any) -> Any:
        """JSON booleans are not measurements (same hardening as Task A6)."""
        if isinstance(value, bool):
            raise ValueError("must be a number, not a boolean")
        return value


class SyncUploadRequest(BaseModel):
    """Explicit upload: the app chooses exactly which records leave the device."""

    source_key: str = Field(max_length=64)
    client_id: str = Field(
        min_length=1,
        max_length=64,
        description="Idempotency key for the whole batch.",
    )
    device_id: int | None = None
    sent_at: datetime | None = None
    records: list[SyncRecordInput] = Field(min_length=1, max_length=MAX_SYNC_BATCH)


class SyncRejectedItem(BaseModel):
    """Per-record rejection reason inside an upload response."""

    client_record_id: str
    code: Literal["invalid_metric", "invalid_value", "unknown_source", "duplicate", "out_of_order"]
    message: str


class SyncFailedItem(BaseModel):
    """A record the server could not store (server-side failure, not a bad record)."""

    client_record_id: str
    code: Literal["storage_error"] = "storage_error"
    message: str
    retryable: bool = Field(
        default=True,
        description="True: resending this record unchanged may succeed later.",
    )


class SyncUploadResponse(BaseModel):
    """Result of one upload batch plus the fresh cursor to persist locally."""

    client_id: str
    accepted: int = Field(ge=0)
    duplicates: int = Field(
        ge=0,
        description="Rows skipped because they already exist (dedup key).",
    )
    rejected: list[SyncRejectedItem]
    failed: list[SyncFailedItem] = Field(
        default_factory=list,
        description="Not stored due to a server-side error; safe to retry unchanged.",
    )
    next_cursor: str | None = None
    server_time: datetime


class SyncChangeItem(BaseModel):
    """One server-side change the app must apply to its local store."""

    op: Literal["upsert", "delete"]
    record_id: int
    changed_at: datetime
    record: HealthRecordRead | None = Field(
        default=None,
        description="Present for upsert, null for delete.",
    )


class SyncChangesResponse(BaseModel):
    """Incremental download page; follow next_cursor until has_more is false."""

    changes: list[SyncChangeItem]
    next_cursor: str | None = None
    has_more: bool = False
    server_time: datetime
