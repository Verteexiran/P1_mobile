"""Report application service (Task A10): deterministic, versioned, explicit.

Thin orchestration between the API and the pure builders: it resolves a
window, loads exactly the rows a report needs (bounded), reuses the A8
aggregates for every number, and stores one row per (user, key) that is
regenerated on re-request. AI narrative (A9) is attached, never
authoritative: numbers come only from ``analytics_math`` / ``readiness``.
No LLM anywhere in this module or its dependencies.
"""

from __future__ import annotations

from datetime import UTC, date, datetime, timedelta

from sqlalchemy.orm import Session

from app.core.errors import ApiException
from app.models.derived import Report
from app.models.user import User
from app.schemas.common import PageMeta
from app.schemas.report import ReportListResponse, ReportMetadata, ReportRead
from app.services import analytics_config as cfg
from app.services.ai_contract import CONTRACT_VERSION as AI_CONTRACT_VERSION

# --- Report kinds (stable keys the mobile apps may hard-code) --------------

REPORT_WEEKLY = "weekly_summary"
REPORT_MONTHLY = "monthly_summary"
REPORT_CUSTOM = "custom_range"
REPORT_DOCTOR = "doctor_summary"

REPORT_KEYS: tuple[str, ...] = (
    REPORT_WEEKLY,
    REPORT_MONTHLY,
    REPORT_CUSTOM,
    REPORT_DOCTOR,
)

# --- Report algorithm identity (bump with any builder change) ---------------

REPORT_ALGORITHM = "report.structured_payload"
REPORT_VERSION = "1.0.0"

# Windows served when the client sends no explicit dates.
WEEKLY_DAYS = 7
MONTHLY_DAYS = 30

# Hard bounds (bounded work, no silent truncation).
MAX_REPORT_DAYS = 90
MAX_REPORT_METRICS = 12
MAX_REPORT_SAMPLES = 20000


def report_ref() -> dict[str, str]:
    """Return the report builder identity (name + immutable version)."""
    return {"name": REPORT_ALGORITHM, "version": REPORT_VERSION}


def build_chart_series(points: list[dict]) -> list[dict]:
    """Project trend points onto the mobile chart shape (date/avg/min/max/count)."""
    series: list[dict] = []
    for point in points:
        series.append(
            {
                "date": point["date"].isoformat()
                if hasattr(point["date"], "isoformat")
                else str(point["date"]),
                "avg": point.get("avg"),
                "min": point.get("min"),
                "max": point.get("max"),
                "count": point.get("count", 0),
            }
        )
    return series


def build_metric_block(
    *,
    metric_type: str,
    summary: dict | None,
    trend_points: list[dict],
    trend: dict | None,
    baseline: dict | None,
) -> dict:
    """One metric section: aggregates plus chart-ready points (all A8 values)."""
    block: dict = {
        "metric_type": metric_type,
        "unit": (summary or {}).get("unit"),
        "count": (summary or {}).get("count", 0),
        "avg": (summary or {}).get("avg"),
        "min": (summary or {}).get("min"),
        "max": (summary or {}).get("max"),
        "first": None,
        "last": None,
        "coverage": (summary or {}).get("coverage"),
        "trend": trend,
        "baseline": baseline,
        "chart": build_chart_series(trend_points),
    }
    first = (summary or {}).get("first")
    last = (summary or {}).get("last")
    block["first"] = first.isoformat() if hasattr(first, "isoformat") else first
    block["last"] = last.isoformat() if hasattr(last, "isoformat") else last
    return block


def build_narrative(
    *,
    key: str,
    start: str,
    end: str,
    metric_count: int,
    record_count: int,
    readiness_score: float | None,
    missing: list[str],
) -> str:
    """Deterministic Markdown body: facts only, no diagnosis, no invented values."""
    lines = [
        f"# {key.replace('_', ' ').title()}",
        "",
        f"Period: {start} to {end}.",
        f"Records stored in this window: {record_count} across {metric_count} metrics.",
    ]
    if readiness_score is None:
        lines.append("Readiness: insufficient data for a score.")
    else:
        lines.append(f"Readiness score: {readiness_score}.")
    if missing:
        lines.append(f"Missing components: {', '.join(missing)}.")
    lines.extend(
        [
            "",
            "Numbers above come from the analytics engine; narrative text "
            "attached by the AI contract must quote them verbatim.",
        ]
    )
    return "\n".join(lines)


def build_limitations(*, coverage_ratio: float | None, truncated: bool) -> list[str]:
    """Explicit limits the mobile app must show next to the numbers."""
    limits: list[str] = []
    if coverage_ratio is not None and coverage_ratio < 1.0:
        limits.append(
            f"Data coverage is partial ({coverage_ratio:.0%} of expected days); "
            "gaps are omitted, never filled."
        )
    if truncated:
        limits.append(
            "The metric list was truncated to the server bound; "
            "request a narrower range for the full breakdown."
        )
    limits.append("This report is informational and is not a medical diagnosis.")
    return limits


def _require_user(db: Session, user_id: int) -> User:
    user = db.get(User, user_id)
    if user is None:
        raise ApiException(401, "unauthorized", "Account for this access token no longer exists.")
    return user


def _status_of(stored: Report) -> str:
    """Reports generate synchronously: a stored row with content is ready.

    The A2 model has no status column (additive v1: nothing to migrate);
    ``pending``/``failed`` remain in the contract for future async work.
    """
    return "ready" if (stored.payload is not None or stored.body is not None) else "pending"


def _metadata(stored: Report) -> ReportMetadata:
    return ReportMetadata(
        id=stored.id,
        key=stored.key,
        title=stored.title,
        status=_status_of(stored),  # type: ignore[arg-type]
        created_at=stored.created_at,
        updated_at=stored.updated_at,
    )


def _window(key: str, start: date | None, end: date | None) -> tuple[date, date]:
    """Resolve the report window (explicit dates or per-kind default)."""
    today = datetime.now(UTC).date()
    if key == REPORT_WEEKLY:
        span = WEEKLY_DAYS
    elif key == REPORT_MONTHLY:
        span = MONTHLY_DAYS
    else:
        span = WEEKLY_DAYS
    if start is None or end is None:
        if start is not None or end is not None:
            raise ApiException(422, "validation_error", "start and end are required together.")
        # Inclusive window: ``span`` calendar days ending today (UTC).
        return today - timedelta(days=span - 1), today
    if start > end:
        raise ApiException(422, "validation_error", "start must not be after end.")
    if (end - start).days + 1 > MAX_REPORT_DAYS:
        raise ApiException(
            422, "validation_error", f"Report window exceeds {MAX_REPORT_DAYS} days."
        )
    return start, end


def _payload_sections(
    db: Session,
    *,
    user_id: int,
    key: str,
    window: tuple[date, date],
) -> dict:
    """Build the structured payload from A8 aggregates (numbers only)."""
    from app.services.analytics_service import AnalyticsService, _day_bounds

    start_day, end_day = window
    start_dt, end_exclusive = _day_bounds(start_day, end_day)
    service = AnalyticsService(db)
    summary = service.summary(user_id=user_id, start=start_dt, end=end_exclusive)
    metrics: list[dict] = []
    for item in summary.metrics[:MAX_REPORT_METRICS]:
        trends = service.trends(
            user_id=user_id,
            metric_type=item.metric_type,
            granularity="day",
            start=start_day,
            end=end_day,
        )
        series = trends.series[0] if trends.series else None
        points = (
            [
                {
                    "date": point.date,
                    "avg": point.avg,
                    "min": point.min,
                    "max": point.max,
                    "count": point.count,
                }
                for point in series.points
            ]
            if series is not None
            else []
        )
        summary_block = {
            "unit": series.unit if series is not None else None,
            "count": item.count,
            "avg": item.avg,
            "min": item.min,
            "max": item.max,
            "first": item.first,
            "last": item.last,
            "coverage": item.coverage.model_dump(mode="json")
            if item.coverage is not None
            else None,
        }
        metrics.append(
            build_metric_block(
                metric_type=item.metric_type,
                summary=summary_block,
                trend_points=points,
                trend=series.trend.model_dump(mode="json")
                if series is not None and series.trend is not None
                else None,
                baseline=series.baseline.model_dump(mode="json")
                if series is not None and series.baseline is not None
                else None,
            )
        )
    readiness_block: dict | None = None
    readiness_notes: list[str] = []
    try:
        stored = service.latest_readiness(user_id=user_id)
        if stored.readiness is not None:
            readiness_block = stored.readiness.model_dump(mode="json")
    except ApiException as exc:
        if exc.status_code != 404:
            raise
        readiness_notes.append("No readiness snapshot: no health records stored.")
    profile_block: dict | None = None
    if key == REPORT_DOCTOR:
        profile_block = _doctor_profile(db, user_id=user_id)
    coverage_block = summary.coverage.model_dump(mode="json") if summary.coverage else None
    coverage_ratio = (summary.coverage.ratio if summary.coverage else None) or 0.0
    sources = sorted({row.get("source") for row in _window_sources(db, user_id, window)})
    payload = {
        "key": key,
        "period": {"start": start_day.isoformat(), "end": end_day.isoformat()},
        "record_count": summary.record_count,
        "metrics": metrics,
        "readiness": readiness_block,
        "readiness_notes": readiness_notes,
        "coverage": coverage_block,
        "sources": [name for name in sources if name],
        "limitations": build_limitations(
            coverage_ratio=coverage_ratio,
            truncated=len(summary.metrics) > MAX_REPORT_METRICS,
        ),
        "algorithm": report_ref(),
        "analytics_algorithm": {
            "name": cfg.PIPELINE_ALGORITHM,
            "version": cfg.PIPELINE_VERSION,
        },
        "ai_contract_version": AI_CONTRACT_VERSION,
    }
    if profile_block is not None:
        payload["profile"] = profile_block
    return payload


def _doctor_profile(db: Session, *, user_id: int) -> dict:
    """Profile sliver for the doctor summary (no credentials, ever)."""
    from sqlalchemy import select

    from app.models.user import UserProfile
    from app.services.profile_service import canonical_measurements

    user = db.get(User, user_id)
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))
    measures = (
        canonical_measurements(profile)
        if profile is not None
        else {"height_cm": None, "weight_kg": None}
    )
    return {
        "display_name": user.display_name if user is not None else None,
        "age": profile.age if profile is not None else None,
        "gender": profile.gender if profile is not None else None,
        "height_cm": measures["height_cm"],
        "weight_kg": measures["weight_kg"],
    }


def _window_sources(db: Session, user_id: int, window: tuple[date, date]) -> list[dict]:
    """Distinct source keys with rows in the window (bounded distinct query)."""
    from sqlalchemy import select

    from app.models.health import HealthRecord, HealthSource
    from app.services.analytics_service import _day_bounds

    start_dt, end_exclusive = _day_bounds(window[0], window[1])
    rows = db.execute(
        select(HealthSource.key)
        .join(HealthRecord, HealthRecord.source_id == HealthSource.id)
        .where(
            HealthRecord.user_id == user_id,
            HealthRecord.measured_at >= start_dt,
            HealthRecord.measured_at < end_exclusive,
        )
        .distinct()
        .limit(32)
    ).all()
    return [{"source": key} for (key,) in rows]


class ReportService:
    """Generate, list, and fetch one report per (user, key)."""

    def __init__(self, db: Session) -> None:
        from app.repositories.report_repository import ReportRepository

        self.db = db
        self.reports = ReportRepository(db)

    def request_report(
        self,
        *,
        user_id: int,
        key: str,
        title: str | None,
        start: date | None,
        end: date | None,
    ) -> ReportMetadata:
        """Build the structured payload now and store it (re-request regenerates)."""
        _require_user(self.db, user_id)
        normalized = (key or "").strip()
        if normalized not in REPORT_KEYS:
            raise ApiException(422, "validation_error", f"Unknown report key: {key}.")
        window = _window(normalized, start, end)
        payload = _payload_sections(self.db, user_id=user_id, key=normalized, window=window)
        readiness = payload.get("readiness") or {}
        body = build_narrative(
            key=normalized,
            start=window[0].isoformat(),
            end=window[1].isoformat(),
            metric_count=len(payload["metrics"]),
            record_count=payload["record_count"],
            readiness_score=readiness.get("score"),
            missing=list(readiness.get("missing_components", [])),
        )
        stored = self.reports.upsert(
            user_id=user_id,
            key=normalized,
            title=title.strip() if title and title.strip() else normalized,
            body=body,
            payload=payload,
        )
        self.db.commit()
        self.db.refresh(stored)
        return _metadata(stored)

    def list_reports(self, *, user_id: int, limit: int, offset: int) -> ReportListResponse:
        """One bounded page of report metadata (no bodies)."""
        _require_user(self.db, user_id)
        total = self.reports.count_for_user(user_id)
        rows = self.reports.list_for_user(user_id, limit=limit, offset=offset)
        return ReportListResponse(
            items=[_metadata(row) for row in rows],
            page=PageMeta(
                limit=limit,
                offset=offset,
                has_more=offset + len(rows) < total,
                total=total,
            ),
        )

    def get_report(self, *, user_id: int, report_id: int) -> ReportRead:
        """One full report of the caller; foreign ids read as not found."""
        _require_user(self.db, user_id)
        stored = self.reports.get_for_user(report_id, user_id)
        if stored is None:
            raise ApiException(404, "not_found", "Report not found.")
        meta = _metadata(stored)
        return ReportRead(
            **meta.model_dump(),
            body=stored.body,
            payload=dict(stored.payload or {}),
        )
