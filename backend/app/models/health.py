"""Health sources, devices, records, provenance, and sync state models."""

from __future__ import annotations

from datetime import datetime
from typing import TYPE_CHECKING

from sqlalchemy import (
    JSON,
    DateTime,
    Float,
    ForeignKey,
    Index,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.session import Base
from app.models.common import TimestampMixin

if TYPE_CHECKING:  # pragma: no cover - typing only, resolved via registry at runtime
    from app.models.user import User


class HealthSource(Base, TimestampMixin):
    """Origin of health data (manual entry, device vendor, imported file)."""

    __tablename__ = "health_sources"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    key: Mapped[str] = mapped_column(String(64), unique=True, nullable=False)
    display_name: Mapped[str] = mapped_column(String(120), nullable=False)

    devices: Mapped[list[Device]] = relationship(back_populates="health_source")
    records: Mapped[list[HealthRecord]] = relationship(back_populates="source")


class Device(Base, TimestampMixin):
    """Physical or virtual device that produced health data."""

    __tablename__ = "devices"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    source_id: Mapped[int | None] = mapped_column(
        ForeignKey("health_sources.id", ondelete="SET NULL"), nullable=True
    )
    name: Mapped[str | None] = mapped_column(String(120), nullable=True)
    external_id: Mapped[str | None] = mapped_column(String(255), nullable=True)
    kind: Mapped[str | None] = mapped_column(String(16), nullable=True)
    brand: Mapped[str | None] = mapped_column(String(16), nullable=True)
    platform: Mapped[str | None] = mapped_column(String(16), nullable=True)
    data_platform: Mapped[str | None] = mapped_column(String(32), nullable=True)
    model: Mapped[str | None] = mapped_column(String(120), nullable=True)
    status: Mapped[str | None] = mapped_column(String(16), nullable=True)
    connected_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    last_import_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    user: Mapped[User] = relationship("User", back_populates="devices")
    health_source: Mapped[HealthSource | None] = relationship(back_populates="devices")
    records: Mapped[list[HealthRecord]] = relationship(back_populates="device")

    __table_args__ = (
        UniqueConstraint("user_id", "external_id", name="uq_devices_user_external"),
        Index("ix_devices_user_id", "user_id"),
        Index("ix_devices_source_id", "source_id"),
        Index("ix_devices_kind_brand_data_platform", "kind", "brand", "data_platform"),
    )


class HealthRecord(Base, TimestampMixin):
    """Canonical health measurement.

    `metric_type` is a free string (heart_rate, blood_pressure, glucose,
    weight, spo2, temperature, ...) so future metrics need no schema change.
    Single-value metrics use `value_num`; composite metrics (blood pressure)
    use `value_num` plus `value_num_secondary`; non-numeric readings use
    `value_text`. Extra vendor fields go in `extra` JSON.
    """

    __tablename__ = "health_records"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    metric_type: Mapped[str] = mapped_column(String(64), nullable=False)
    value_num: Mapped[float | None] = mapped_column(Float, nullable=True)
    value_num_secondary: Mapped[float | None] = mapped_column(Float, nullable=True)
    value_text: Mapped[str | None] = mapped_column(Text, nullable=True)
    unit: Mapped[str | None] = mapped_column(String(32), nullable=True)
    measured_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_id: Mapped[int | None] = mapped_column(
        ForeignKey("health_sources.id", ondelete="SET NULL"), nullable=True
    )
    device_id: Mapped[int | None] = mapped_column(
        ForeignKey("devices.id", ondelete="SET NULL"), nullable=True
    )
    source_record_id: Mapped[str | None] = mapped_column(String(255), nullable=True)
    # Sync provenance (Task A7): client-generated row id of the upload batch
    # entry that created this record — unique per user, null for records that
    # arrived through the single-record endpoint.
    client_record_id: Mapped[str | None] = mapped_column(String(255), nullable=True)
    extra: Mapped[dict | None] = mapped_column(JSON, nullable=True)

    user: Mapped[User] = relationship("User")
    source: Mapped[HealthSource | None] = relationship(back_populates="records")
    device: Mapped[Device | None] = relationship(back_populates="records")
    provenance: Mapped[list[HealthProvenance]] = relationship(
        back_populates="record", cascade="all, delete-orphan"
    )

    __table_args__ = (
        UniqueConstraint(
            "user_id",
            "metric_type",
            "measured_at",
            "source_id",
            "source_record_id",
            name="uq_health_records_dedup",
        ),
        Index("ix_health_records_user_measured", "user_id", "measured_at"),
        Index("ix_health_records_user_metric_measured", "user_id", "metric_type", "measured_at"),
        Index("ix_health_records_device_id", "device_id"),
        Index("ix_health_records_source_id", "source_id"),
        Index("uq_health_records_client_record_id", "user_id", "client_record_id", unique=True),
    )


class HealthProvenance(Base, TimestampMixin):
    """Audit trail for how a health record arrived or changed."""

    __tablename__ = "health_provenance"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    record_id: Mapped[int] = mapped_column(
        ForeignKey("health_records.id", ondelete="CASCADE"), nullable=False
    )
    event: Mapped[str] = mapped_column(String(64), nullable=False)
    detail: Mapped[str | None] = mapped_column(Text, nullable=True)

    record: Mapped[HealthRecord] = relationship(back_populates="provenance")

    __table_args__ = (Index("ix_health_provenance_record_id", "record_id"),)


class SyncState(Base, TimestampMixin):
    """Per-user, per-source sync cursor (opaque string, no sync logic in A2)."""

    __tablename__ = "sync_states"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    source_id: Mapped[int] = mapped_column(
        ForeignKey("health_sources.id", ondelete="CASCADE"), nullable=False
    )
    cursor: Mapped[str | None] = mapped_column(String(255), nullable=True)

    __table_args__ = (
        UniqueConstraint("user_id", "source_id", name="uq_sync_states_user_source"),
        Index("ix_sync_states_user_id", "user_id"),
    )


class SyncBatch(Base, TimestampMixin):
    """One processed upload batch: idempotency record + batch-level metadata.

    Task A7: ``unique (user_id, client_id)`` makes a retried batch replay the
    stored result instead of writing again; the JSON columns keep the exact
    per-record outcomes (accepted/duplicates/rejected/failed) so nothing is
    silently lost between a client's request and its retry.
    """

    __tablename__ = "sync_batches"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    source_id: Mapped[int | None] = mapped_column(
        ForeignKey("health_sources.id", ondelete="CASCADE"), nullable=True
    )
    client_id: Mapped[str] = mapped_column(String(64), nullable=False)
    record_count: Mapped[int] = mapped_column(nullable=False)
    accepted: Mapped[int] = mapped_column(nullable=False)
    duplicates: Mapped[int] = mapped_column(nullable=False)
    rejected: Mapped[list] = mapped_column(JSON, nullable=False)
    failed: Mapped[list] = mapped_column(JSON, nullable=False)
    next_cursor: Mapped[str | None] = mapped_column(String(255), nullable=True)

    __table_args__ = (
        UniqueConstraint("user_id", "client_id", name="uq_sync_batches_user_client"),
        Index("ix_sync_batches_user_id", "user_id"),
    )
