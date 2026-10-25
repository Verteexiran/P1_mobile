"""Canonical health record schemas (ORM models stay out of API payloads).

Task A6: technical validation lives here (types, finiteness, required value,
unit coherence is documented per metric) while medical interpretation never
does — a technically valid but medically unusual measurement is accepted.
"""

import math
from datetime import datetime
from typing import Any

from pydantic import BaseModel, Field, StrictFloat, field_validator, model_validator

from app.schemas.common import PageMeta

MANUAL_METRICS = (
    "heart_rate",
    "blood_pressure",
    "glucose",
    "weight",
    "spo2",
    "temperature",
    "steps",
    "sleep",
)

# Value slots: at least one must carry the measurement.
_VALUE_FIELDS = ("value_num", "value_num_secondary", "value_text")


def _reject_blank_text(value: str | None) -> str | None:
    """Trim surrounding whitespace; blank text is not a value."""
    if value is None:
        return None
    stripped = value.strip()
    return stripped or None


def _check_finite(value: float | None) -> float | None:
    """Reject NaN/inf (JSON allows the literals; SQLite must never store them)."""
    if value is None:
        return None
    if isinstance(value, bool) or not math.isfinite(value):
        raise ValueError("must be a finite number")
    return value


def _check_metric_specific(values: dict[str, Any]) -> None:
    """Metric-specific technical bounds for the two new backend metrics."""
    metric_type = values.get("metric_type")
    value_num = values.get("value_num")
    if metric_type == "steps":
        if value_num is None:
            raise ValueError("steps requires value_num")
        if isinstance(value_num, bool) or not isinstance(value_num, int | float):
            raise ValueError("steps value_num must be a number")
        if not float(value_num).is_integer():
            raise ValueError("steps value_num must be an integer")
        if value_num < 0 or value_num > 100000:
            raise ValueError("steps value_num must be between 0 and 100000")
    elif metric_type == "sleep":
        if value_num is None:
            raise ValueError("sleep requires value_num")
        if isinstance(value_num, bool) or not isinstance(value_num, int | float):
            raise ValueError("sleep value_num must be a number")
        if value_num <= 0 or value_num > 1440:
            raise ValueError("sleep value_num must be between 0 and 1440 minutes")


def _check_has_value(values: dict[str, Any]) -> None:
    if all(values.get(field) is None for field in _VALUE_FIELDS):
        raise ValueError("at least one of value_num, value_num_secondary, value_text is required")


class HealthRecordCreate(BaseModel):
    """Payload for logging one canonical measurement (service layer)."""

    user_id: int
    metric_type: str = Field(min_length=1, max_length=64)
    measured_at: datetime
    value_num: StrictFloat | None = None
    value_num_secondary: StrictFloat | None = None
    value_text: str | None = Field(default=None, max_length=1000)
    unit: str | None = Field(default=None, max_length=32)
    source_id: int | None = None
    device_id: int | None = None
    source_record_id: str | None = Field(default=None, max_length=255)
    extra: dict[str, Any] | None = None

    @field_validator("value_num", "value_num_secondary")
    @classmethod
    def _finite_numbers(cls, value: float | None) -> float | None:
        return _check_finite(value)

    @field_validator("value_text", "unit", "source_record_id", "metric_type")
    @classmethod
    def _trimmed_text(cls, value: str | None) -> str | None:
        return _reject_blank_text(value)

    @model_validator(mode="after")
    def _value_required(self) -> "HealthRecordCreate":
        _check_has_value(self.__dict__)
        _check_metric_specific(self.__dict__)
        return self


class HealthRecordCreateRequest(BaseModel):
    """API create body: identity comes from the auth context, never the body.

    ``source_key`` (stable string such as ``manual``) is used instead of the
    internal ``source_id`` so the contract survives database re-seeds; the
    service layer resolves it later.
    """

    metric_type: str = Field(min_length=1, max_length=64)
    measured_at: datetime
    value_num: StrictFloat | None = None
    value_num_secondary: StrictFloat | None = None
    value_text: str | None = Field(default=None, max_length=1000)
    unit: str | None = Field(default=None, max_length=32)
    source_key: str | None = Field(default=None, max_length=64)
    device_id: int | None = None
    source_record_id: str | None = Field(default=None, max_length=255)
    extra: dict[str, Any] | None = None

    @model_validator(mode="before")
    @classmethod
    def _reject_client_identity(cls, data: Any) -> Any:
        """Identity comes only from the access token, never the body (ADR-0002)."""
        if isinstance(data, dict) and "user_id" in data:
            raise ValueError(
                "Identity comes only from the access token; 'user_id' must not be sent."
            )
        return data

    @field_validator("value_num", "value_num_secondary")
    @classmethod
    def _finite_request_numbers(cls, value: float | None) -> float | None:
        return _check_finite(value)

    @field_validator("value_text", "unit", "source_record_id", "metric_type", "source_key")
    @classmethod
    def _trimmed_text(cls, value: str | None) -> str | None:
        return _reject_blank_text(value)

    @model_validator(mode="after")
    def _value_required(self) -> "HealthRecordCreateRequest":
        _check_has_value(self.__dict__)
        _check_metric_specific(self.__dict__)
        return self


class HealthRecordRead(BaseModel):
    """Response shape for a stored canonical measurement."""

    model_config = {"from_attributes": True}

    id: int
    user_id: int
    metric_type: str
    value_num: float | None = None
    value_num_secondary: float | None = None
    value_text: str | None = None
    unit: str | None = None
    measured_at: datetime
    source_id: int | None = None
    device_id: int | None = None
    source_record_id: str | None = None
    extra: dict[str, Any] | None = None
    created_at: datetime
    updated_at: datetime


class HealthRecordListResponse(BaseModel):
    """Page of canonical records ordered by measured_at then id."""

    items: list[HealthRecordRead]
    page: PageMeta
