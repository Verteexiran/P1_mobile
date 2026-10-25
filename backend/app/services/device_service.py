"""Device application service (Task A10): registry over the A2 model.

Thin orchestration behind the frozen A3 contract:

- identity comes only from the access token (ADR-0002);
- source_key resolves through the seeded health_sources table;
- same external_id re-registered by the same user is idempotent;
- foreign devices read as 404, never leak;
- status derives from the device's latest health_record (never_synced,
  synced, stale, error, unknown) with no vendor logic.
"""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.errors import ApiException
from app.models.health import Device, HealthRecord, HealthSource
from app.models.user import User
from app.repositories.device_repository import DeviceRepository
from app.repositories.health_source_repository import KNOWN_SOURCES, HealthSourceRepository
from app.schemas.common import PageMeta
from app.schemas.device import (
    DeviceListResponse,
    DeviceRead,
    DeviceStatusResponse,
    HealthSourceListResponse,
    HealthSourceRef,
)

# A device whose latest record is older than this is reported stale.
STALE_AFTER_DAYS = 7

# Closed sets validated client-side by the schema Literals and re-checked
# server-side for defense in depth.
_KINDS = {"phone", "watch"}
_BRANDS = {"samsung", "apple", "xiaomi", "other", "unknown"}
_PLATFORMS = {"android", "ios"}
_DATA_PLATFORMS = {"health_connect", "healthkit", "manual"}
_STATUSES = {"active", "disconnected"}


def _require_user(db: Session, user_id: int) -> User:
    user = db.get(User, user_id)
    if user is None:
        raise ApiException(401, "unauthorized", "Account for this access token no longer exists.")
    return user


def _to_read(device: Device) -> DeviceRead:
    source = device.health_source
    return DeviceRead(
        id=device.id,
        name=device.name,
        external_id=device.external_id,
        kind=device.kind,
        brand=device.brand,
        platform=device.platform,
        data_platform=device.data_platform,
        model=device.model,
        status=device.status,
        connected_at=device.connected_at,
        last_import_at=device.last_import_at,
        source=(
            HealthSourceRef(id=source.id, key=source.key, display_name=source.display_name)
            if source is not None
            else None
        ),
        created_at=device.created_at,
        updated_at=device.updated_at,
    )


def _validate_optional(
    kind: str | None,
    brand: str | None,
    platform: str | None,
    data_platform: str | None,
    status: str | None,
) -> None:
    if kind is not None and kind not in _KINDS:
        raise ApiException(422, "validation_error", f"kind must be one of {sorted(_KINDS)}.")
    if brand is not None and brand not in _BRANDS:
        raise ApiException(422, "validation_error", f"brand must be one of {sorted(_BRANDS)}.")
    if platform is not None and platform not in _PLATFORMS:
        raise ApiException(
            422, "validation_error", f"platform must be one of {sorted(_PLATFORMS)}."
        )
    if data_platform is not None and data_platform not in _DATA_PLATFORMS:
        raise ApiException(
            422, "validation_error", f"data_platform must be one of {sorted(_DATA_PLATFORMS)}."
        )
    if status is not None and status not in _STATUSES:
        raise ApiException(422, "validation_error", f"status must be one of {sorted(_STATUSES)}.")


class DeviceService:
    """Registry operations for one authenticated user."""

    def __init__(self, db: Session) -> None:
        self.db = db
        self.devices = DeviceRepository(db)
        self.sources = HealthSourceRepository(db)

    def register(
        self,
        *,
        user_id: int,
        name: str | None,
        external_id: str | None,
        source_key: str,
        kind: str | None = None,
        brand: str | None = None,
        platform: str | None = None,
        data_platform: str | None = None,
        model: str | None = None,
        status: str | None = None,
    ) -> tuple[DeviceRead, bool]:
        """Register a device; same external_id replays the stored row.

        When ``kind`` is provided the upsert identity is
        ``(user_id, kind, brand, data_platform)``; otherwise the existing
        ``external_id`` rule applies. Old clients (no ``kind``) are unchanged.
        """
        _require_user(self.db, user_id)
        _validate_optional(kind, brand, platform, data_platform, status)
        key = (source_key or "").strip()
        if not key:
            raise ApiException(422, "validation_error", "source_key must not be blank.")
        source = self.sources.get_by_key(key)
        if source is None:
            # Same rule as sync (ADR vocabulary): seeded keys are created on
            # first use so fresh databases behave alike; anything else is
            # rejected instead of inventing vocabulary from client input.
            known = dict(KNOWN_SOURCES)
            if key not in known:
                raise ApiException(422, "validation_error", "Unknown source_key.")
            source = self.sources.get_or_create(key, known[key])
            self.db.flush()
        now = datetime.now(UTC)
        external = external_id.strip() if external_id else None

        if kind is not None:
            existing = self.db.scalar(
                select(Device).where(
                    Device.user_id == user_id,
                    Device.kind == kind,
                    Device.brand == brand,
                    Device.data_platform == data_platform,
                )
            )
            if existing is not None:
                # Idempotent re-register: refresh the row's mutable fields.
                existing.name = name.strip() or None if name else None
                existing.external_id = external
                existing.platform = platform
                existing.model = model
                existing.status = status or existing.status
                self.db.commit()
                self.db.refresh(existing)
                return _to_read(existing), False
        elif external:
            existing = self.db.scalar(
                select(Device).where(Device.user_id == user_id, Device.external_id == external)
            )
            if existing is not None:
                return _to_read(existing), False

        device = Device(
            user_id=user_id,
            source_id=source.id,
            name=name.strip() or None if name else None,
            external_id=external,
            kind=kind,
            brand=brand,
            platform=platform,
            data_platform=data_platform,
            model=model,
            status=status or "active",
            connected_at=now if (status or "active") == "active" else None,
        )
        self.db.add(device)
        try:
            self.db.commit()
        except IntegrityError as exc:
            self.db.rollback()
            raise ApiException(409, "conflict", "external_id already registered.") from exc
        self.db.refresh(device)
        return _to_read(device), True

    def set_status(self, *, user_id: int, device_id: int, status_value: str) -> DeviceRead:
        """Set a device's status (active | disconnected). Owner-scoped; never deletes."""
        _require_user(self.db, user_id)
        if status_value not in _STATUSES:
            raise ApiException(
                422, "validation_error", f"status must be one of {sorted(_STATUSES)}."
            )
        device = self.db.get(Device, device_id)
        if device is None or device.user_id != user_id:
            raise ApiException(404, "not_found", "Device not found.")
        device.status = status_value
        self.db.commit()
        self.db.refresh(device)
        return _to_read(device)

    def set_last_import_at(self, *, user_id: int, device_id: int, when: datetime) -> DeviceRead:
        """Set last_import_at (UTC ISO-8601). Owner-scoped."""
        _require_user(self.db, user_id)
        device = self.db.get(Device, device_id)
        if device is None or device.user_id != user_id:
            raise ApiException(404, "not_found", "Device not found.")
        device.last_import_at = when
        self.db.commit()
        self.db.refresh(device)
        return _to_read(device)

    def list_devices(self, *, user_id: int, limit: int, offset: int) -> DeviceListResponse:
        """One bounded page of the caller's devices ordered by id."""
        _require_user(self.db, user_id)
        total = (
            self.db.scalar(
                select(func.count()).select_from(Device).where(Device.user_id == user_id)
            )
            or 0
        )
        rows = list(
            self.db.scalars(
                select(Device)
                .where(Device.user_id == user_id)
                .order_by(Device.id)
                .limit(limit)
                .offset(offset)
            ).all()
        )
        return DeviceListResponse(
            items=[_to_read(row) for row in rows],
            page=PageMeta(
                limit=limit,
                offset=offset,
                has_more=offset + len(rows) < total,
                total=total,
            ),
        )

    def list_sources(self, *, user_id: int) -> HealthSourceListResponse:
        """All known sources (fixed list, not paginated)."""
        _require_user(self.db, user_id)
        rows = list(self.db.scalars(select(HealthSource).order_by(HealthSource.key)).all())
        return HealthSourceListResponse(
            items=[
                HealthSourceRef(id=row.id, key=row.key, display_name=row.display_name)
                for row in rows
            ]
        )

    def get_device(self, *, user_id: int, device_id: int) -> DeviceRead:
        """One device of the caller; foreign ids read as not found."""
        _require_user(self.db, user_id)
        device = self.db.get(Device, device_id)
        if device is None or device.user_id != user_id:
            raise ApiException(404, "not_found", "Device not found.")
        return _to_read(device)

    def get_status(self, *, user_id: int, device_id: int) -> DeviceStatusResponse:
        """Latest sync-facing status derived from stored records."""
        _require_user(self.db, user_id)
        device = self.db.get(Device, device_id)
        if device is None or device.user_id != user_id:
            raise ApiException(404, "not_found", "Device not found.")
        latest = self.db.scalar(
            select(func.max(HealthRecord.measured_at)).where(
                HealthRecord.user_id == user_id,
                HealthRecord.device_id == device.id,
            )
        )
        source = device.health_source
        source_key = source.key if source is not None else None
        if latest is None:
            return DeviceStatusResponse(
                device_id=device.id,
                status="never_synced",
                last_sync_at=None,
                source_key=source_key,
                message=None,
            )
        naive = latest if latest.tzinfo is None else latest.astimezone(UTC)
        naive = naive.replace(tzinfo=None)
        age = datetime.now(UTC).replace(tzinfo=None) - naive
        status = "synced" if age <= timedelta(days=STALE_AFTER_DAYS) else "stale"
        return DeviceStatusResponse(
            device_id=device.id,
            status=status,  # type: ignore[arg-type]
            last_sync_at=latest,
            source_key=source_key,
            message=None,
        )
