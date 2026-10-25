"""Device endpoints: registration, status, and health-source information.

Task A10 implements all five operations behind the frozen A3 contract.
Identity comes only from the access token (ADR-0002); the handlers are
thin adapters that pass ``user_id`` to ``DeviceService``. No vendor
logic lives here: every source reduces to a stable ``source_key``.
"""

from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Body, Depends, Path, Query, Response, status
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.device import (
    DeviceListResponse,
    DeviceRead,
    DeviceRegisterRequest,
    DeviceStatusResponse,
    HealthSourceListResponse,
)
from app.services.device_service import DeviceService

router = APIRouter(prefix="/devices", tags=["devices"])

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]

NOT_FOUND = {404: {"model": ApiError, "description": "Device not found."}}
CONFLICT = {409: {"model": ApiError, "description": "external_id already registered."}}

# This router is complete: no 501 remains, only auth/validation/not-found.
DEVICE_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}


@router.post(
    "",
    response_model=DeviceRead,
    status_code=status.HTTP_201_CREATED,
    summary="Register a device",
    description=(
        "Registers the calling device under a health source. Re-registering "
        "the same identity for the same user is idempotent (returns the "
        "existing device). Identity is ``(user_id, kind, brand, data_platform)`` "
        "when ``kind`` is provided, otherwise the existing ``external_id`` rule."
    ),
    responses={**DEVICE_RESPONSES, **CONFLICT},
)
def register_device(
    current_user: UserDep,
    payload: DeviceRegisterRequest,
    db: DbDep,
    response: Response,
) -> DeviceRead:
    read, created = DeviceService(db).register(
        user_id=current_user,
        name=payload.name,
        external_id=payload.external_id,
        source_key=payload.source_key,
        kind=payload.kind,
        brand=payload.brand,
        platform=payload.platform,
        data_platform=payload.data_platform,
        model=payload.model,
        status=payload.status,
    )
    if not created:
        response.status_code = status.HTTP_200_OK
    return read


@router.patch(
    "/{device_id}",
    response_model=DeviceRead,
    summary="Update a device",
    description=(
        "Partially updates a device owned by the authenticated user. Accepts "
        "``status`` (active | disconnected) and/or ``last_import_at`` "
        "(UTC ISO-8601). Disconnecting sets status ``disconnected`` and never "
        "deletes records."
    ),
    responses={**DEVICE_RESPONSES, **NOT_FOUND, **CONFLICT},
)
def patch_device(
    current_user: UserDep,
    device_id: Annotated[int, Path(description="Server id of the device.")],
    payload: Annotated[dict, Body(description="Fields to update: status and/or last_import_at.")],
    db: DbDep,
) -> DeviceRead:
    status_value = payload.get("status")
    last_import_at = payload.get("last_import_at")
    # Convert ISO-8601 string to datetime if needed
    if last_import_at is not None and isinstance(last_import_at, str):
        last_import_at = datetime.fromisoformat(last_import_at)
    service = DeviceService(db)
    if status_value is not None:
        return service.set_status(
            user_id=current_user, device_id=device_id, status_value=status_value
        )
    if last_import_at is not None:
        return service.set_last_import_at(
            user_id=current_user, device_id=device_id, when=last_import_at
        )
    # Nothing to update: return the stored row unchanged.
    return service.get_device(user_id=current_user, device_id=device_id)


@router.get(
    "",
    response_model=DeviceListResponse,
    summary="List my devices",
    description="All devices registered by the authenticated user.",
    responses=DEVICE_RESPONSES,
)
def list_devices(
    current_user: UserDep,
    db: DbDep,
    limit: Annotated[int, Query(ge=1, le=500)] = 100,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> DeviceListResponse:
    return DeviceService(db).list_devices(user_id=current_user, limit=limit, offset=offset)


@router.get(
    "/sources",
    response_model=HealthSourceListResponse,
    summary="List health sources",
    description=(
        "Known data origins (manual, apple_health, google_fit, ...). "
        "Small fixed list, not paginated. Registered before this route "
        "matches {device_id}."
    ),
    responses=DEVICE_RESPONSES,
)
def list_sources(current_user: UserDep, db: DbDep) -> HealthSourceListResponse:
    return DeviceService(db).list_sources(user_id=current_user)


@router.get(
    "/{device_id}",
    response_model=DeviceRead,
    summary="Get one device",
    description="Returns a device owned by the authenticated user.",
    responses={**DEVICE_RESPONSES, **NOT_FOUND},
)
def get_device(
    current_user: UserDep,
    db: DbDep,
    device_id: Annotated[int, Path(description="Server id of the device.")],
) -> DeviceRead:
    return DeviceService(db).get_device(user_id=current_user, device_id=device_id)


@router.get(
    "/{device_id}/status",
    response_model=DeviceStatusResponse,
    summary="Get device sync status",
    description=(
        "Latest status: never_synced (no sync yet), synced (fresh), "
        "stale (older than the source's expected interval), error, unknown."
    ),
    responses={**DEVICE_RESPONSES, **NOT_FOUND},
)
def get_device_status(
    current_user: UserDep,
    db: DbDep,
    device_id: Annotated[int, Path(description="Server id of the device.")],
) -> DeviceStatusResponse:
    return DeviceService(db).get_status(user_id=current_user, device_id=device_id)


__all__ = ["DEVICE_RESPONSES", "router"]
