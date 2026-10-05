"""Profile business logic (Task A5): read/update the authenticated user's profile.

Rules enforced here:

- identity comes only from the access token — the handler passes ``user_id``
  from the auth context, so nothing in the request can pick another user
  (ADR-0002);
- profile data (name, age, gender, height, weight, locale, timezone) lives in
  ``user_profiles`` and is fully separate from credentials (``users`` keeps
  ``password_hash``, owned by the auth domain);
- a profile row is provisioned lazily on first read so ``created_at`` /
  ``updated_at`` always describe the profile record itself (auditability);
- measurements are stored as value+unit pairs; the ``canonical_*`` helpers
  convert them to metric for analytics, AI context, and reports.
"""

from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session as DbSession

from app.core.errors import ApiException
from app.models.user import User, UserProfile
from app.schemas.profile import ProfileRead, ProfileUpdate

# Conversion factors to the canonical metric units (cm / kg).
_HEIGHT_TO_CM = {"cm": 1.0, "m": 100.0, "in": 2.54}
_WEIGHT_TO_KG = {"kg": 1.0, "lb": 0.45359237}


def canonical_height_cm(value: float | None, unit: str | None) -> float | None:
    """Convert a stored height to centimetres (None when unset)."""
    if value is None or unit is None:
        return None
    return round(value * _HEIGHT_TO_CM[unit], 4)


def canonical_weight_kg(value: float | None, unit: str | None) -> float | None:
    """Convert a stored weight to kilograms (None when unset)."""
    if value is None or unit is None:
        return None
    return round(value * _WEIGHT_TO_KG[unit], 4)


def canonical_measurements(profile: UserProfile) -> dict[str, float | None]:
    """Metric measurements for analytics/AI/report consumers (cm and kg).

    Some consumers only ever need comparable numbers; they call this instead of
    re-implementing unit maths (see ``docs/api/profile.md``).
    """
    return {
        "height_cm": canonical_height_cm(profile.height_value, profile.height_unit),
        "weight_kg": canonical_weight_kg(profile.weight_value, profile.weight_unit),
    }


def _get_user(db: DbSession, user_id: int) -> User:
    """Load the token's user; a token for a deleted account is unauthorized."""
    user = db.get(User, user_id)
    if user is None:
        raise ApiException(401, "unauthorized", "Account for this access token no longer exists.")
    return user


def _get_or_create_profile(db: DbSession, user: User) -> UserProfile:
    """Return the user's profile row, creating an empty one on first access."""
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    if profile is None:
        profile = UserProfile(user_id=user.id)
        db.add(profile)
        db.commit()
        db.refresh(profile)
    return profile


def _to_read(user: User, profile: UserProfile) -> ProfileRead:
    """Map the account + profile rows onto the contract response."""
    return ProfileRead(
        user_id=user.id,
        email=user.email,
        phone=user.phone,
        name=user.display_name,
        display_name=user.display_name,
        age=profile.age,
        gender=profile.gender,
        height=profile.height_value,
        height_unit=profile.height_unit,
        weight=profile.weight_value,
        weight_unit=profile.weight_unit,
        locale=profile.locale,
        timezone=profile.timezone,
        created_at=profile.created_at,
        updated_at=profile.updated_at,
    )


def read_profile(db: DbSession, user_id: int) -> ProfileRead:
    """Return the caller's profile (creates the empty profile row if needed)."""
    user = _get_user(db, user_id)
    return _to_read(user, _get_or_create_profile(db, user))


def update_profile(db: DbSession, user_id: int, payload: ProfileUpdate) -> ProfileRead:
    """Apply a partial update to the caller's profile; null clears a field.

    The target is always ``user_id`` from the access token, so a client cannot
    address another user (the body rejects ``user_id`` outright — ADR-0002).
    """
    user = _get_user(db, user_id)
    profile = _get_or_create_profile(db, user)
    fields = payload.model_fields_set

    # ``name`` is the profile-facing name; it is stored in users.display_name
    # (the frozen A3 field) so there is exactly one source of truth (ADR-0009).
    if "name" in fields:
        user.display_name = payload.name
    elif "display_name" in fields:
        user.display_name = payload.display_name

    if "age" in fields:
        profile.age = payload.age
    if "gender" in fields:
        profile.gender = payload.gender
    if "height" in fields:
        profile.height_value = payload.height
        profile.height_unit = payload.height_unit
    if "weight" in fields:
        profile.weight_value = payload.weight
        profile.weight_unit = payload.weight_unit
    if "locale" in fields:
        profile.locale = payload.locale
    if "timezone" in fields:
        profile.timezone = payload.timezone

    db.commit()
    db.refresh(profile)
    return _to_read(user, profile)
