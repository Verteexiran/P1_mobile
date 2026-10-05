"""Profile contract schemas (get/update of the current user's profile).

A3 froze ``ProfileRead``/``ProfileUpdate``; Task A5 extends them additively with
the person's demographics — ``name``, ``age``, ``gender`` and ``height``/
``weight`` as **value+unit pairs** — kept separate from authentication
credentials (Task A4).

Validation is technical only: types, unit coherence, and ranges for physically
impossible values. No clinical judgement is made anywhere in this module.
"""

from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, Field, field_validator, model_validator

# The only units and categories the API accepts (extend additively only).
HEIGHT_UNITS = ("cm", "m", "in")
WEIGHT_UNITS = ("kg", "lb")
GENDERS = ("female", "male", "other", "prefer_not_to_say")
AGE_MIN, AGE_MAX = 0, 130

# Deliberately wide per-unit bounds: they reject values no human body can have
# (and obvious typos), never "unhealthy" values — interpretation is the
# product's job, not this API's.
MEASUREMENT_RANGES: dict[tuple[str, str], tuple[float, float]] = {
    ("height", "cm"): (30.0, 300.0),
    ("height", "m"): (0.3, 3.0),
    ("height", "in"): (12.0, 120.0),
    ("weight", "kg"): (1.0, 500.0),
    ("weight", "lb"): (2.0, 1100.0),
}

# (value field, unit field) pairs that must always travel together.
MEASUREMENT_PAIRS = (("height", "height_unit"), ("weight", "weight_unit"))


def _number(value: float) -> str:
    """Render a bound without a trailing ``.0`` (30.0 -> '30')."""
    return str(int(value)) if float(value).is_integer() else str(value)


def _measurement_error(field: str, value: float, unit: str) -> ValueError:
    """Build the validation error for an out-of-range measurement."""
    low, high = MEASUREMENT_RANGES[(field, unit)]
    return ValueError(
        f"{field}={value} {unit} is outside the physically possible range "
        f"({_number(low)}-{_number(high)} {unit})."
    )


class ProfileRead(BaseModel):
    """Current user's account plus profile fields (never other users).

    ``name`` is the profile-facing name and ``display_name`` its frozen A3
    alias — both always carry the same value (see ADR-0009).
    """

    user_id: int
    email: str | None = None
    phone: str | None = None
    name: str | None = None
    display_name: str | None = Field(
        default=None, description="Frozen A3 alias of `name`; always identical to it."
    )
    age: int | None = Field(default=None, description="Completed years, 0-130.")
    gender: Literal["female", "male", "other", "prefer_not_to_say"] | None = None
    height: float | None = Field(default=None, description="Numeric height; unit in `height_unit`.")
    height_unit: Literal["cm", "m", "in"] | None = None
    weight: float | None = Field(default=None, description="Numeric weight; unit in `weight_unit`.")
    weight_unit: Literal["kg", "lb"] | None = None
    locale: str | None = Field(
        default=None,
        max_length=16,
        description="BCP-47 tag, e.g. fa-IR or en-US.",
    )
    timezone: str | None = Field(
        default=None,
        max_length=64,
        description="IANA name, e.g. Asia/Tehran.",
    )
    created_at: datetime
    updated_at: datetime


class ProfileUpdate(BaseModel):
    """PATCH/PUT body: only fields present in the request change; null clears.

    Rejects client-supplied identity, requires a measurement's value and unit to
    travel together, and range-checks every value against its unit.
    """

    name: str | None = Field(default=None, min_length=1, max_length=120)
    display_name: str | None = Field(default=None, min_length=1, max_length=120)
    age: int | None = Field(default=None, ge=AGE_MIN, le=AGE_MAX)
    gender: Literal["female", "male", "other", "prefer_not_to_say"] | None = None
    height: float | None = None
    height_unit: Literal["cm", "m", "in"] | None = None
    weight: float | None = None
    weight_unit: Literal["kg", "lb"] | None = None
    locale: str | None = Field(default=None, max_length=16)
    timezone: str | None = Field(default=None, max_length=64)

    @model_validator(mode="before")
    @classmethod
    def _reject_client_identity(cls, data: Any) -> Any:
        """Identity comes only from the access token, never the body (ADR-0002)."""
        if isinstance(data, dict) and "user_id" in data:
            raise ValueError(
                "Identity comes only from the access token; 'user_id' must not be sent."
            )
        return data

    @field_validator("name", "display_name", "locale", "timezone")
    @classmethod
    def _strip_text(cls, value: str | None) -> str | None:
        """Trim surrounding whitespace; blank text is not a value."""
        if value is None:
            return None
        stripped = value.strip()
        if not stripped:
            raise ValueError("must not be blank")
        return stripped

    @model_validator(mode="after")
    def _validate_update(self) -> "ProfileUpdate":
        """Enforce the frozen 'at least one field' rule, aliasing, and units."""
        fields = self.model_fields_set
        if not fields:
            raise ValueError("Provide at least one field to update.")

        if "name" in fields and "display_name" in fields and self.name != self.display_name:
            raise ValueError("'name' and 'display_name' are the same field; send one value.")

        for value_field, unit_field in MEASUREMENT_PAIRS:
            value = getattr(self, value_field)
            unit = getattr(self, unit_field)
            has_value = value_field in fields
            has_unit = unit_field in fields
            if value is not None:
                if unit is None:
                    raise ValueError(f"'{unit_field}' is required when '{value_field}' is sent.")
                low, high = MEASUREMENT_RANGES[(value_field, unit)]
                if not low <= value <= high:
                    raise _measurement_error(value_field, value, unit)
            elif has_value and not has_unit:
                # Clearing a measurement takes both halves ({"height": null,
                # "height_unit": null}) so a stale unit is never left behind.
                raise ValueError(f"'{unit_field}' is required when '{value_field}' is sent.")
            if has_unit and not has_value:
                # A unit-only edit is refused: it would silently reinterpret the
                # stored value (150 "cm" must never become 150 "in").
                raise ValueError(f"'{value_field}' is required when '{unit_field}' is sent.")
        return self
