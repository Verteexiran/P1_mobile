"""Analytics endpoints: readiness result, trends, summary data.

Task A8 implements all three operations with a deterministic, versioned engine
(``app/services/analytics_service.py`` — no LLM anywhere). The handlers stay
thin: identity comes only from the access token (ADR-0002), queries are
validated by the frozen shapes plus the additive A8 parameters, and the service
owns the math, the bounds, and the snapshot persistence.

Additive-only since Task A3: ``/analytics/trends`` gained ``granularity`` and
the custom ``start``/``end`` range (``days`` still works exactly as before),
and every response gained optional fields (``readiness``, ``observations``,
``coverage``, ``trend``, ``baseline``, ``algorithm_version``).
"""

from datetime import date, datetime
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session as DbSession

from app.api.deps import require_user
from app.core.errors import ApiError
from app.db.session import get_db
from app.schemas.analytics import (
    ReadinessResultRead,
    SummaryResponse,
    TrendsResponse,
)
from app.services.analytics_service import AnalyticsService

router = APIRouter(prefix="/analytics", tags=["analytics"])

DbDep = Annotated[DbSession, Depends(get_db)]
UserDep = Annotated[int, Depends(require_user)]

NOT_FOUND = {404: {"model": ApiError, "description": "No readiness result exists yet."}}

# This router is complete: no 501 remains, only auth/validation/not-found.
ANALYTICS_RESPONSES: dict[int, dict[str, object]] = {
    401: {"model": ApiError, "description": "Missing or invalid credentials."},
    422: {"model": ApiError, "description": "Request validation failed."},
}


@router.get(
    "/readiness/latest",
    response_model=ReadinessResultRead,
    summary="Get my latest readiness result",
    description=(
        "Deterministic, versioned readiness snapshot (0-100) computed from the "
        "records stored for this account. Read-through and idempotent: "
        "identical data plus the same algorithm version reuses the stored "
        "snapshot instead of writing another. `score` is null when too little "
        "history exists — `readiness.insufficient_data`, "
        "`readiness.missing_components`, and `readiness.confidence` say exactly "
        "what is missing; 404 means no records are stored at all."
    ),
    responses=NOT_FOUND,
)
def latest_readiness(current_user: UserDep, db: DbDep) -> ReadinessResultRead:
    return AnalyticsService(db).latest_readiness(user_id=current_user)


@router.get(
    "/trends",
    response_model=TrendsResponse,
    summary="Get metric trends",
    description=(
        "Per-bucket aggregates (avg/min/max/count) for one metric, plus data "
        "coverage, a detected trend, and the metric's personal baseline. "
        "`granularity` selects daily/weekly/monthly buckets and an explicit "
        "`start`/`end` range replaces the `days` look-back (both required "
        "together). Buckets without data are omitted from `points`."
    ),
)
def trends(
    current_user: UserDep,
    db: DbDep,
    metric_type: Annotated[str, Query(min_length=1, max_length=64, description="e.g. heart_rate.")],
    days: Annotated[int, Query(ge=1, le=365)] = 30,
    granularity: Annotated[
        Literal["day", "week", "month"],
        Query(description="Bucket size: day (default), week (ISO Monday), month."),
    ] = "day",
    start: Annotated[
        date | None,
        Query(description="Custom range start (inclusive); requires `end`."),
    ] = None,
    end: Annotated[
        date | None,
        Query(description="Custom range end (inclusive); requires `start`."),
    ] = None,
) -> TrendsResponse:
    return AnalyticsService(db).trends(
        user_id=current_user,
        metric_type=metric_type,
        days=days,
        granularity=granularity,
        start=start,
        end=end,
    )


@router.get(
    "/summary",
    response_model=SummaryResponse,
    summary="Get a windowed summary",
    description=(
        "Record counts and per-metric aggregates between two timestamps "
        "(`start` inclusive, `end` exclusive), each metric annotated with its "
        "day coverage, detected trend, and personal baseline. Metrics with no "
        "records in the window are omitted; the echoed `period` is the "
        "requested window verbatim."
    ),
)
def summary(
    current_user: UserDep,
    db: DbDep,
    start: Annotated[datetime, Query(description="Inclusive window start (ISO 8601).")],
    end: Annotated[datetime, Query(description="Exclusive window end (ISO 8601).")],
) -> SummaryResponse:
    return AnalyticsService(db).summary(user_id=current_user, start=start, end=end)


__all__ = ["ANALYTICS_RESPONSES", "router"]
