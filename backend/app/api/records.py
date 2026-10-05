"""Health record endpoints: retrieval, creation, filtering, date ranges.

Task A6 implements the three record operations. Identity comes only from the
access token (ADR-0002); the handlers are thin adapters that pass ``user_id``
from the auth context to ``HealthRecordService``. No vendor logic lives here:
every source reduces to ``source_key``/``source_record_id``/``device_id``.
"""

from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, Path, Query, Response, status
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.health_record import (
    HealthRecordCreateRequest,
    HealthRecordListResponse,
    HealthRecordRead,
)
from app.services.health_record_service import HealthRecordService

router = APIRouter(prefix="/health", tags=["health"])

NOT_FOUND = {404: {"model": ApiError, "description": "Record not found."}}

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]


@router.get(
    "/records",
    response_model=HealthRecordListResponse,
    summary="List my health records",
    description=(
        "Filtered, paginated view of the records the user chose to store on "
        "the server. Supports metric, source, device, and inclusive date-range "
        "filters. Always one bounded page ordered by measured_at then id."
    ),
)
def list_records(
    current_user: UserDep,
    db: DbDep,
    metric_type: Annotated[
        str | None,
        Query(max_length=64, description="Only records of this metric, e.g. heart_rate."),
    ] = None,
    source_key: Annotated[
        str | None,
        Query(
            max_length=64,
            description="Only records from this source (manual, apple_health, google_fit).",
        ),
    ] = None,
    start: Annotated[
        datetime | None,
        Query(description="Inclusive lower bound for measured_at (ISO 8601)."),
    ] = None,
    end: Annotated[
        datetime | None,
        Query(description="Inclusive upper bound for measured_at (ISO 8601)."),
    ] = None,
    device_id: Annotated[int | None, Query(description="Only records from this device.")] = None,
    limit: Annotated[int, Query(ge=1, le=500)] = 100,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> HealthRecordListResponse:
    return HealthRecordService(db).list_records(
        user_id=current_user,
        metric_type=metric_type,
        source_key=source_key,
        device_id=device_id,
        start=start,
        end=end,
        limit=limit,
        offset=offset,
    )


@router.post(
    "/records",
    response_model=HealthRecordRead,
    status_code=status.HTTP_201_CREATED,
    summary="Create a health record",
    description=(
        "Stores one canonical measurement. Identity comes from the auth "
        "context, never the body. Idempotent: re-posting the same "
        "(metric, measured time, source, vendor id) tuple returns the stored "
        "record with 200 instead of inserting again. At least one value slot "
        "(value_num, value_num_secondary, value_text) is required; unusual "
        "but technically valid values are accepted."
    ),
)
def create_record(
    current_user: UserDep, payload: HealthRecordCreateRequest, db: DbDep, response: Response
) -> HealthRecordRead:
    record, created = HealthRecordService(db).create_record(
        user_id=current_user,
        metric_type=payload.metric_type,
        measured_at=payload.measured_at,
        value_num=payload.value_num,
        value_num_secondary=payload.value_num_secondary,
        value_text=payload.value_text,
        unit=payload.unit,
        source_key=payload.source_key,
        device_id=payload.device_id,
        source_record_id=payload.source_record_id,
        extra=payload.extra,
    )
    if not created:
        # Idempotent re-post: the stored row is returned with 200.
        response.status_code = status.HTTP_200_OK
    return HealthRecordRead.model_validate(record)


@router.get(
    "/records/{record_id}",
    response_model=HealthRecordRead,
    summary="Get one health record",
    description="Returns a single record owned by the authenticated user.",
    responses=NOT_FOUND,
)
def get_record(
    current_user: UserDep,
    db: DbDep,
    record_id: Annotated[int, Path(description="Server id of the record.")],
) -> HealthRecordRead:
    return HealthRecordRead.model_validate(
        HealthRecordService(db).get_record(user_id=current_user, record_id=record_id)
    )


__all__ = ["HEALTH_RESPONSES", "router"]

# This router is complete: no 501 remains, only auth/validation/not-found.
HEALTH_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}
