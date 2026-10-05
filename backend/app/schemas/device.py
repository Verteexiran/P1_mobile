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
    """Register the calling device; same external_id is idempotent per user."""

    name: str | None = Field(default=None, max_length=120)
    external_id: str | None = Field(
        default=None,
        max_length=255,
        description="Stable OS/vendor device id.",
    )
    source_key: str = Field(max_length=64, description="HealthSource key this device syncs from.")


class DeviceRead(BaseModel):
    """A registered device of the authenticated user."""

    model_config = {"from_attributes": True}

    id: int
    name: str | None = None
    external_id: str | None = None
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
