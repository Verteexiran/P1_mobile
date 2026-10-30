"""Analytics application service (Task A8): deterministic, versioned, explicit.

Thin orchestration between the API and the pure engine: it resolves windows
and loads exactly the rows a computation needs. Every rule it applies is
documented — nothing here branches on vendors, invents values, or calls a
model. There is no LLM anywhere in this module or its dependencies.

Boundaries that matter:

- **Bounded work.** Every window is capped (``MAX_RANGE_DAYS``) and every load
  is capped (``MAX_METRIC_SAMPLES``); exceeding a cap is a ``422``, never a
  silent truncation of the numbers the user sees.
- **Per-user isolation.** Every read is scoped to the caller's ``user_id``
  from the access token (ADR-0002); there is no client-supplied owner.
"""

from __future__ import annotations

from datetime import UTC, date, datetime, time, timedelta

from sqlalchemy.orm import Session

from app.core.errors import ApiException
from app.models.user import User
from app.repositories.health_record_repository import HealthRecordRepository
from app.schemas.analytics import (
    SummaryMetric,
    SummaryPeriod,
    SummaryResponse,
    TrendSeries,
    TrendsResponse,
)
from app.services import analytics_config as cfg
from app.services.analytics_math import (
    Sample,
    aggregate_samples,
    canonical_unit,
    compute_baseline,
    coverage,
    mean,
    prior_baseline_window,
    resolve_range,
    retain_window,
    round_value,
    trend_summary,
)

SUMMARY_WINDOW_BASIS = "calendar_days_with_records"
TREND_BUCKET_BASIS = "buckets_with_data"


def _utcnow() -> datetime:
    return datetime.now(UTC)


def utc_today() -> date:
    """Today in UTC — the only clock the analytics engine reads."""
    return datetime.now(UTC).date()


def _naive_utc(value: datetime) -> datetime:
    """Normalize an API datetime to naive UTC (what the storage layer holds)."""
    if value.tzinfo is None:
        return value
    return value.astimezone(UTC).replace(tzinfo=None)


class AnalyticsService:
    """Range analytics, baselines, and trends."""

    def __init__(self, db: Session) -> None:
        self.db = db
        self.records = HealthRecordRepository(db)

    # --- Authentication / authorization -------------------------------------

    def _require_user(self, user_id: int) -> None:
        """A token for a deleted account is unauthorized, not empty data."""
        if self.db.get(User, user_id) is None:
            raise ApiException(
                401, "unauthorized", "Account for this access token no longer exists."
            )

    # --- Row loading (bounded, numeric-only where the math needs numbers) ---

    def _metric_samples(
        self, user_id: int, metric_type: str, start: date, end: date
    ) -> list[Sample]:
        """Numeric samples of one metric across an inclusive calendar range."""
        rows = self.records.list_metric_samples(
            user_id,
            metric_type=metric_type,
            start=datetime.combine(start, time.min),
            end_exclusive=datetime.combine(end + timedelta(days=1), time.min),
            limit=cfg.MAX_METRIC_SAMPLES + 1,
        )
        self._reject_overflow(len(rows))
        return [
            Sample(measured_at=row.measured_at, value=row.value_num, unit=row.unit) for row in rows
        ]

    def _window_rows(self, user_id: int, start: datetime, end_exclusive: datetime) -> list:
        """Every stored record in a half-open datetime window."""
        rows = self.records.list_window(
            user_id,
            start=start,
            end_exclusive=end_exclusive,
            limit=cfg.MAX_METRIC_SAMPLES + 1,
        )
        self._reject_overflow(len(rows))
        return rows

    @staticmethod
    def _reject_overflow(count: int) -> None:
        """Refuse oversized work instead of silently computing on a subset."""
        if count > cfg.MAX_METRIC_SAMPLES:
            raise ApiException(
                422,
                "validation_error",
                (
                    f"Too many records for one analytics request "
                    f"(limit {cfg.MAX_METRIC_SAMPLES}); narrow the range or the metric."
                ),
            )

    # --- GET /analytics/trends ----------------------------------------------

    def trends(
        self,
        *,
        user_id: int,
        metric_type: str,
        days: int = cfg.DEFAULT_TREND_DAYS,
        granularity: str = cfg.DAY_GRANULARITY,
        start: date | None = None,
        end: date | None = None,
        today: date | None = None,
    ) -> TrendsResponse:
        """Bucketed aggregates for one metric, with coverage, trend, baseline."""
        self._require_user(user_id)
        resolved = resolve_range(
            today=today or utc_today(),
            days=days,
            granularity=granularity,
            start=start,
            end=end,
        )
        baseline_start, _ = prior_baseline_window(resolved.end)
        load_start = min(resolved.start, baseline_start)
        samples = self._metric_samples(user_id, metric_type, load_start, resolved.end)
        usable = retain_window(samples, resolved.start, resolved.end)
        unit = canonical_unit(metric_type, usable or samples)
        points, pairs = aggregate_samples(usable, resolved.buckets, resolved.granularity)
        series = TrendSeries(
            metric_type=metric_type,
            unit=unit,
            period=resolved.period,
            points=points,
            granularity=resolved.granularity,
            coverage=coverage(len(resolved.buckets), len(points), TREND_BUCKET_BASIS),
            trend=trend_summary(pairs),
            baseline=compute_baseline(
                samples, metric_type=metric_type, as_of=resolved.end, unit=unit
            ),
        )
        return TrendsResponse(
            series=[series],
            generated_at=_utcnow(),
            algorithm_version=cfg.PIPELINE_VERSION,
        )

    # --- GET /analytics/summary ---------------------------------------------

    def summary(
        self,
        *,
        user_id: int,
        start: datetime,
        end: datetime,
        today: date | None = None,  # noqa: ARG002 - accepted for service symmetry
    ) -> SummaryResponse:
        """Windowed aggregates per metric with coverage, trend, and baseline.

        ``start`` is inclusive and ``end`` exclusive (the frozen A3 rule); the
        echoed ``period`` is the caller's window verbatim, while the query
        bounds are normalized to naive UTC so an offset-carrying request filters
        the instant the client actually meant.
        """
        self._require_user(user_id)
        start_naive = _naive_utc(start)
        end_naive = _naive_utc(end)
        if end_naive <= start_naive:
            raise ApiException(422, "validation_error", "end must be after start.")
        last_day = (end_naive - timedelta(microseconds=1)).date()
        days = [
            start_naive.date() + timedelta(days=index)
            for index in range((last_day - start_naive.date()).days + 1)
        ]
        if len(days) > cfg.MAX_RANGE_DAYS:
            raise ApiException(
                422,
                "validation_error",
                f"Range too long: at most {cfg.MAX_RANGE_DAYS} days are supported.",
            )
        baseline_start, _ = prior_baseline_window(last_day)
        load_start = min(start_naive, datetime.combine(baseline_start, time.min))
        rows = self._window_rows(user_id, load_start, end_naive)

        window_rows = []
        baseline_rows = []
        for row in rows:
            stamp = _naive_utc(row.measured_at)
            if start_naive <= stamp < end_naive:
                window_rows.append(row)
            else:
                baseline_rows.append(row)

        metrics = [
            self._summary_metric(metric_type, window_rows, baseline_rows, days, last_day)
            for metric_type in sorted({row.metric_type for row in window_rows})
        ]
        covered_days = {_naive_utc(row.measured_at).date() for row in window_rows}
        return SummaryResponse(
            period=SummaryPeriod(start=start, end=end),
            record_count=len(window_rows),
            metrics=metrics,
            generated_at=_utcnow(),
            algorithm_version=cfg.PIPELINE_VERSION,
            coverage=coverage(len(days), len(covered_days), SUMMARY_WINDOW_BASIS),
        )

    @staticmethod
    def _summary_metric(
        metric_type: str,
        window_rows: list,
        baseline_rows: list,
        days: list[date],
        anchor: date,
    ) -> SummaryMetric:
        """Aggregate one metric over the window (statistics + A8 annotations)."""
        metric_rows = [row for row in window_rows if row.metric_type == metric_type]
        values = [row.value_num for row in metric_rows if row.value_num is not None]
        series_samples = [
            Sample(measured_at=row.measured_at, value=row.value_num, unit=row.unit)
            for row in metric_rows
            if row.value_num is not None
        ]
        baseline_samples = [
            Sample(measured_at=row.measured_at, value=row.value_num, unit=row.unit)
            for row in baseline_rows
            if row.metric_type == metric_type and row.value_num is not None
        ]
        _, pairs = aggregate_samples(series_samples, days, cfg.DAY_GRANULARITY)
        covered_days = {_naive_utc(row.measured_at).date() for row in metric_rows}
        return SummaryMetric(
            metric_type=metric_type,
            count=len(metric_rows),
            first=metric_rows[0].measured_at,
            last=metric_rows[-1].measured_at,
            avg=round_value(mean(values)) if values else None,
            min=min(values) if values else None,
            max=max(values) if values else None,
            coverage=coverage(len(days), len(covered_days), SUMMARY_WINDOW_BASIS),
            trend=trend_summary(pairs),
            baseline=compute_baseline(
                baseline_samples,
                metric_type=metric_type,
                as_of=anchor,
                unit=canonical_unit(metric_type, series_samples or baseline_samples),
            ),
        )
