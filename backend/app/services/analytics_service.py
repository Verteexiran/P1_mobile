"""Analytics application service (Task A8): deterministic, versioned, explicit.

Thin orchestration between the API and the pure engines: it resolves windows,
loads exactly the rows a computation needs, calls ``analytics_math`` /
``readiness``, and stores readiness snapshots. Every rule it applies is a
documented A8 rule — nothing here branches on vendors, invents values, or
calls a model. There is no LLM anywhere in this module or its dependencies.

Boundaries that matter:

- **Bounded work.** Every window is capped (``MAX_RANGE_DAYS``) and every load
  is capped (``MAX_METRIC_SAMPLES``); exceeding a cap is a ``422``, never a
  silent truncation of the numbers the user sees.
- **Explicit insufficiency.** When history is too thin, the readiness result
  carries ``score: null`` + ``insufficient_data`` + ``missing_components`` +
  ``confidence: none``, and the endpoint still answers ``200``. ``404`` is
  reserved for "this account has no records at all".
- **Idempotent snapshots.** A snapshot's fingerprint is a hash of the
  deterministic result; recomputing identical data reuses the stored row, so
  calling the endpoint twice writes at most one row and returns the same one.
- **Per-user isolation.** Every read is scoped to the caller's ``user_id``
  from the access token (ADR-0002); there is no client-supplied owner.
"""

from __future__ import annotations

import hashlib
import json
import logging
from datetime import UTC, date, datetime, time, timedelta

from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.errors import ApiException
from app.models.derived import ReadinessResult
from app.models.user import User
from app.repositories.health_record_repository import HealthRecordRepository
from app.repositories.readiness_result_repository import ReadinessResultRepository
from app.schemas.analytics import (
    InsightRead,
    ReadinessResultRead,
    ReadinessScoreRead,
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
    normalize_metric_samples,
    prior_baseline_window,
    resolve_range,
    retain_window,
    round_value,
    trend_summary,
)
from app.services.readiness import (
    COMPONENT_METRICS,
    ReadinessInputs,
    build_insights,
    compute_readiness,
    readiness_lookback_window,
    readiness_summary,
)

logger = logging.getLogger(__name__)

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


def _day_bounds(start: date, end: date) -> tuple[datetime, datetime]:
    """Half-open datetime bounds covering the inclusive calendar range."""
    return (
        datetime.combine(start, time.min),
        datetime.combine(end + timedelta(days=1), time.min),
    )


def _fingerprint(snapshot: dict) -> str:
    """Content hash of the deterministic part of a snapshot.

    Canonical JSON (sorted keys, no whitespace) means the hash depends only on
    the numbers and labels, never on dict insertion order — so identical input
    data and algorithm version always yield the same fingerprint.
    """
    canonical = json.dumps(snapshot, sort_keys=True, separators=(",", ":"), default=str)
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


class AnalyticsService:
    """Range analytics, baselines, insights, and readiness snapshots."""

    def __init__(self, db: Session) -> None:
        self.db = db
        self.records = HealthRecordRepository(db)
        self.readiness = ReadinessResultRepository(db)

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

    # --- GET /analytics/readiness/latest ------------------------------------

    def latest_readiness(self, *, user_id: int, today: date | None = None) -> ReadinessResultRead:
        """Return the caller's readiness snapshot — computed, stored, reused.

        Read-through by design (documented in ``docs/api/analytics.md``): the
        result is computed deterministically, and a snapshot row is written only
        when its fingerprint is new. Calling this twice with unchanged data
        returns the same stored row (same id, same ``created_at``), which is why
        no background job is needed and retries can never pile up rows.
        ``404`` means "this account has no records at all", never "the score is
        low" — insufficient history is an explicit ``200`` (``score: null``).
        """
        self._require_user(user_id)
        if self.records.count_for_user(user_id) == 0:
            raise ApiException(
                404, "not_found", "No readiness result yet: no health records are stored."
            )
        anchor = today or utc_today()
        inputs = self._readiness_inputs(user_id, anchor)
        result = compute_readiness(inputs)
        observations = build_insights(inputs, result)
        snapshot = self._snapshot_payload(result, observations, anchor)
        fingerprint = snapshot["fingerprint"]
        stored = self.readiness.get_by_fingerprint(user_id, fingerprint)
        if stored is None:
            stored = self._store_snapshot(user_id, result, snapshot, fingerprint)
        return _to_readiness_read(stored)

    def _readiness_inputs(self, user_id: int, anchor: date) -> ReadinessInputs:
        """Load and normalize exactly what the readiness engine may see."""
        start, end = readiness_lookback_window(anchor)
        rows = self._window_rows(user_id, *_day_bounds(start, end))
        raw: dict[str, list[Sample]] = {}
        days: set[date] = set()
        for row in rows:
            days.add(_naive_utc(row.measured_at).date())
            if row.value_num is None:
                continue
            raw.setdefault(row.metric_type, []).append(
                Sample(measured_at=row.measured_at, value=row.value_num, unit=row.unit)
            )
        samples: dict[str, list[Sample]] = {}
        excluded: dict[str, list[str]] = {}
        for metric in COMPONENT_METRICS.values():
            normalized = normalize_metric_samples(raw.get(metric, []), metric)
            samples[metric] = normalized.samples
            if normalized.excluded_units:
                excluded[metric] = normalized.excluded_units
        return ReadinessInputs(
            as_of=anchor,
            samples=samples,
            days_with_records=days,
            excluded_units=excluded,
        )

    @staticmethod
    def _snapshot_payload(
        result: ReadinessScoreRead,
        observations: list[InsightRead],
        anchor: date,
    ) -> dict:
        """Build the stored snapshot (deterministic part + volatility metadata).

        The fingerprint covers only the deterministic part, so the same data
        and algorithm version always hash identically even though
        ``generated_at`` differs between calls.
        """
        deterministic = {
            "as_of": anchor.isoformat(),
            "algorithm_version": result.algorithm.version,
            "readiness": result.model_dump(mode="json"),
            "observations": [item.model_dump(mode="json") for item in observations],
        }
        return {
            **deterministic,
            "generated_at": _utcnow().isoformat(),
            "fingerprint": _fingerprint(deterministic),
        }

    def _store_snapshot(
        self,
        user_id: int,
        result: ReadinessScoreRead,
        snapshot: dict,
        fingerprint: str,
    ) -> ReadinessResult:
        """Insert the snapshot row; a concurrent duplicate resolves to the row."""
        try:
            stored = self.readiness.create(
                user_id=user_id,
                score=result.score,
                summary=readiness_summary(result),
                payload=snapshot,
                algorithm_version=result.algorithm.version,
                fingerprint=fingerprint,
            )
            self.db.commit()
            self.db.refresh(stored)
            return stored
        except IntegrityError:
            # The unique (user_id, fingerprint) constraint won the race: the
            # snapshot already exists, so return it instead of failing a read.
            self.db.rollback()
            existing = self.readiness.get_by_fingerprint(user_id, fingerprint)
            if existing is None:  # pragma: no cover - only on an unrelated conflict
                raise
            return existing


def _to_readiness_read(stored: ReadinessResult) -> ReadinessResultRead:
    """Project a stored snapshot onto the frozen response plus A8 fields."""
    payload = stored.payload or {}
    readiness = payload.get("readiness")
    observations = payload.get("observations") or []
    return ReadinessResultRead(
        id=stored.id,
        score=stored.score,
        summary=stored.summary,
        payload=stored.payload,
        created_at=stored.created_at,
        readiness=ReadinessScoreRead.model_validate(readiness) if readiness else None,
        observations=[InsightRead.model_validate(item) for item in observations],
    )
