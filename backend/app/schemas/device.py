"""Device registration, device status, and health-source contract schemas."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field

from app.schemas.common import PageMeta


class HealthSourceRef(BaseModel):
    """Reference to a health-data origin (stable key, e.g. manual)."""

    model_config = {"from_attributes": True}

    id: int
    key: str = Field(
        description="Stable key used in requests: manual, apple_health, google_fit, ..."
    )
    display_name: str


class HealthSourceListResponse(BaseModel):
    """All known health sources (small fixed list, not paginated)."""

    items: list[HealthSourceRef]


class DeviceRegisterRequest(BaseModel):
    """Register the calling device; same external_id is idempotent per user.

    All B1 fields are optional. ``kind``/``brand``/``data_platform`` form the
    upsert identity when ``kind`` is provided; otherwise the existing
    ``external_id`` rule applies. ``status`` defaults to ``active`` for new
    rows.
    """

    name: str | None = Field(default=None, max_length=120)
    external_id: str | None = Field(
        default=None,
        max_length=255,
        description="Stable OS/vendor device id.",
    )
    source_key: str = Field(max_length=64, description="HealthSource key this device syncs from.")
    kind: Literal["phone", "watch"] | None = Field(
        default=None,
        description="Device kind: phone or watch.",
    )
    brand: Literal["samsung", "apple", "xiaomi", "other", "unknown"] | None = Field(
        default=None,
        description="Watch brand (phones may leave unset).",
    )
    platform: Literal["android", "ios"] | None = Field(
        default=None,
        description="Mobile OS: android or ios.",
    )
    data_platform: Literal["health_connect", "healthkit", "manual"] | None = Field(
        default=None,
        description="Health store that feeds this device.",
    )
    model: str | None = Field(default=None, max_length=120, description="Device model name.")
    status: Literal["active", "disconnected"] | None = Field(
        default=None,
        description="Device status: active or disconnected.",
    )


class DeviceRead(BaseModel):
    """A registered device of the authenticated user."""

    model_config = {"from_attributes": True}

    id: int
    name: str | None = None
    external_id: str | None = None
    kind: str | None = None
    brand: str | None = None
    platform: str | None = None
    data_platform: str | None = None
    model: str | None = None
    status: str | None = None
    connected_at: datetime | None = None
    last_import_at: datetime | None = None
    source: HealthSourceRef | None = None
    created_at: datetime
    updated_at: datetime


class DeviceStatusResponse(BaseModel):
    """Latest sync-facing status of one device (contract: five states)."""

    device_id: int
    status: Literal["unknown", "never_synced", "synced", "stale", "error"]
    last_sync_at: datetime | None = None
    source_key: str | None = None
    message: str | None = Field(
        default=None,
        description="Human-readable detail when status is error.",
    )


class DeviceListResponse(BaseModel):
    """Page of the authenticated user's devices."""

    items: list[DeviceRead]
    page: PageMeta
