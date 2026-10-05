"""Profile endpoints: read and update the authenticated user's profile.

Task A5 implements the behavior behind the frozen A3 contract. Identity comes
only from the access token (ADR-0002); the handlers are thin adapters that pass
``user_id`` from the auth context to ``app.services.profile_service``.

``GET``/``PATCH`` are the frozen contract; ``PUT`` is provided as an alias with
the same partial-update semantics (a client may send the whole profile or just
the fields that change).
"""

from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.profile import ProfileRead, ProfileUpdate
from app.services import profile_service

router = APIRouter(prefix="/profile", tags=["profile"])

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]

PARTIAL_DESCRIPTION = (
    "Partial update: only the fields present in the body change, an explicit "
    "null clears a field, and at least one field is required. A measurement "
    "must always send its value and unit together (e.g. height + height_unit), "
    "and every value is range-checked against its unit."
)


@router.get(
    "",
    response_model=ProfileRead,
    summary="Get my profile",
    description=(
        "Returns the account and profile fields of the authenticated user only; "
        "the profile row is provisioned empty on first access."
    ),
)
def get_profile(current_user: UserDep, db: DbDep) -> ProfileRead:
    return profile_service.read_profile(db, current_user)


@router.patch(
    "",
    response_model=ProfileRead,
    summary="Update my profile (partial)",
    description=PARTIAL_DESCRIPTION,
)
def update_profile(current_user: UserDep, payload: ProfileUpdate, db: DbDep) -> ProfileRead:
    return profile_service.update_profile(db, current_user, payload)


@router.put(
    "",
    response_model=ProfileRead,
    summary="Update my profile (PUT alias)",
    description=(
        "Identical semantics to PATCH — including partial updates — provided for "
        "clients that prefer PUT. " + PARTIAL_DESCRIPTION
    ),
)
def replace_profile(current_user: UserDep, payload: ProfileUpdate, db: DbDep) -> ProfileRead:
    return profile_service.update_profile(db, current_user, payload)


__all__ = ["PROFILE_RESPONSES", "router"]

# This router is complete: no 501 remains, only credential/validation failures.
PROFILE_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}
