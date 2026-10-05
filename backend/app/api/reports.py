"""Report endpoints: request, metadata/status, retrieval.

Task A10 implements all three operations behind the frozen A3 contract.
Identity comes only from the access token (ADR-0002); the handlers are
thin adapters that pass ``user_id`` to ``ReportService``. Reports are
generated synchronously and stored ready, so mobile renders structured
data (and its own PDF) without polling a queue.
"""

from typing import Annotated

from fastapi import APIRouter, Depends, Path, Query, status
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.report import (
    ReportListResponse,
    ReportMetadata,
    ReportRead,
    ReportRequest,
)
from app.services.report_service import ReportService

router = APIRouter(prefix="/reports", tags=["reports"])

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]

NOT_FOUND = {404: {"model": ApiError, "description": "Report not found."}}

# This router is complete: no 501 remains, only auth/validation/not-found.
REPORT_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}


@router.post(
    "",
    response_model=ReportMetadata,
    status_code=status.HTTP_202_ACCEPTED,
    summary="Request a report",
    description=(
        "Builds the structured report now and returns metadata with status ready; "
        "fetch GET /reports/{report_id} for the full body and payload."
    ),
    responses=REPORT_RESPONSES,
)
def request_report(current_user: UserDep, payload: ReportRequest, db: DbDep) -> ReportMetadata:
    params = payload.params
    return ReportService(db).request_report(
        user_id=current_user,
        key=payload.key,
        title=payload.title,
        start=params.start if params else None,
        end=params.end if params else None,
    )


@router.get(
    "",
    response_model=ReportListResponse,
    summary="List my reports (metadata only)",
    description="Paginated report metadata without bodies; fetch one report for its content.",
    responses=REPORT_RESPONSES,
)
def list_reports(
    current_user: UserDep,
    db: DbDep,
    limit: Annotated[int, Query(ge=1, le=500)] = 50,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> ReportListResponse:
    return ReportService(db).list_reports(user_id=current_user, limit=limit, offset=offset)


@router.get(
    "/{report_id}",
    response_model=ReportRead,
    summary="Get one report with status and body",
    description="Full report; body is null while status is pending/running.",
    responses={**REPORT_RESPONSES, **NOT_FOUND},
)
def get_report(
    current_user: UserDep,
    db: DbDep,
    report_id: Annotated[int, Path(description="Server id of the report.")],
) -> ReportRead:
    return ReportService(db).get_report(user_id=current_user, report_id=report_id)


__all__ = ["REPORT_RESPONSES", "router"]
