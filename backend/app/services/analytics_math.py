"""Deterministic analytics math (Task A8) — pure functions, no I/O.

Everything here is a total function of its arguments: no database, no clock,
no randomness, no logging, no global state. That is what makes the product
promise "same input data + same algorithm version = same output" testable at
the unit level, independently of HTTP and persistence.

Conventions:

- ``Sample`` timestamps are naive UTC — the same representation the database
  stores — and a bucket is a *calendar* bucket in UTC.
- Computed aggregates (``avg``, trend numbers, baseline statistics) are
  rounded to ``analytics_config.ROUND_DIGITS``; raw observed values
  (``min``/``max``/baseline extremes) are published exactly as stored.
- Impossible requests raise ``ApiException(422)``; nothing is ever silently
  truncated, clamped, or guessed.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date, datetime, timedelta

from app.core.errors import ApiException
from app.schemas.analytics import (
    BaselineRead,
    DataCoverage,
    PeriodBounds,
    TrendPoint,
    TrendSummary,
)
from app.services import analytics_config as cfg

WEEK_STEP_DAYS = 7


@dataclass(frozen=True)
class Sample:
    """One numeric measurement: when it was taken, its value, and its unit."""

    measured_at: datetime  # naive UTC, exactly as stored
    value: float
    unit: str | None = None

    @property
    def day(self) -> date:
        """Calendar day of the measurement (UTC)."""
        return self.measured_at.date()


@dataclass(frozen=True)
class ResolvedRange:
    """A validated analytics window plus its bucket labels."""

    start: date
    end: date
    granularity: str
    buckets: list[date] = field(default_factory=list)

    @property
    def period(self) -> PeriodBounds:
        """The published calendar period."""
        return PeriodBounds(start=self.start, end=self.end)


@dataclass(frozen=True)
class NormalizedSamples:
    """Metric samples converted to the canonical unit, with what was dropped."""

    samples: list[Sample] = field(default_factory=list)
    excluded_units: list[str] = field(default_factory=list)


def round_value(value: float, digits: int = cfg.ROUND_DIGITS) -> float:
    """Round a computed number the one way the whole engine rounds."""
    return round(value, digits)


def clamp(value: float, low: float = 0.0, high: float = 1.0) -> float:
    """Clamp a ratio into ``[low, high]``."""
    return max(low, min(high, value))


def mean(values: list[float]) -> float:
    """Arithmetic mean of a non-empty sequence."""
    return sum(values) / len(values)


def sample_stddev(values: list[float]) -> float | None:
    """Sample standard deviation (n-1); ``None`` below two samples.

    Rounded like every other computed number, so the value serializes the same
    way wherever it is published.
    """
    if len(values) < 2:
        return None
    average = mean(values)
    variance = sum((value - average) ** 2 for value in values) / (len(values) - 1)
    return round_value(variance**0.5)


def window_ending(end: date, days: int) -> tuple[date, date]:
    """Inclusive calendar window of ``days`` days ending at ``end``."""
    return end - timedelta(days=days - 1), end


def prior_baseline_window(
    as_of: date,
    window_days: int = cfg.BASELINE_WINDOW_DAYS,
    recent_days: int = cfg.RECENT_WINDOW_DAYS,
) -> tuple[date, date]:
    """The baseline window: prior history, never overlapping the recent days.

    Comparing "now" against a baseline that already contains now would damp
    the very change the comparison is looking for, so the recent window is
    excluded by construction.
    """
    end = as_of - timedelta(days=recent_days)
    return window_ending(end, window_days)


def month_start(day: date) -> date:
    """First day of the month containing ``day``."""
    return day.replace(day=1)


def next_month_start(day: date) -> date:
    """First day of the month after ``day``."""
    if day.month == 12:
        return date(day.year + 1, 1, 1)
    return date(day.year, day.month + 1, 1)


def bucket_of(day: date, granularity: str) -> date:
    """Calendar bucket label for ``day`` (day, ISO Monday, or month start)."""
    if granularity == cfg.DAY_GRANULARITY:
        return day
    if granularity == cfg.WEEK_GRANULARITY:
        return day - timedelta(days=day.weekday())
    if granularity == cfg.MONTH_GRANULARITY:
        return month_start(day)
    raise ApiException(422, "validation_error", f"Unsupported granularity: {granularity}.")


def bucket_labels(start: date, end: date, granularity: str) -> list[date]:
    """Every bucket overlapping the inclusive range, in ascending order.

    Weekly buckets are labelled by their ISO Monday and monthly buckets by the
    first of the month, so the first/last bucket of a range that does not align
    to those boundaries is intentionally partial.
    """
    labels: list[date] = []
    cursor = bucket_of(start, granularity)
    last = bucket_of(end, granularity)
    while cursor <= last:
        labels.append(cursor)
        if granularity == cfg.DAY_GRANULARITY:
            cursor += timedelta(days=1)
        elif granularity == cfg.WEEK_GRANULARITY:
            cursor += timedelta(days=WEEK_STEP_DAYS)
        else:
            cursor = next_month_start(cursor)
    return labels


def resolve_range(
    *,
    today: date,
    days: int = cfg.DEFAULT_TREND_DAYS,
    granularity: str = cfg.DAY_GRANULARITY,
    start: date | None = None,
    end: date | None = None,
) -> ResolvedRange:
    """Validate and resolve the requested range into buckets.

    ``days`` is the A3-frozen look-back (used when no explicit range is given);
    ``start``/``end`` are the additive custom range and must be supplied
    together. Everything outside the documented bounds is a ``422``.
    """
    if granularity not in cfg.GRANULARITIES:
        raise ApiException(422, "validation_error", f"Unsupported granularity: {granularity}.")
    if (start is None) != (end is None):
        raise ApiException(422, "validation_error", "start and end must be provided together.")
    if start is None or end is None:
        if not 1 <= days <= cfg.MAX_TREND_DAYS:
            raise ApiException(
                422, "validation_error", f"days must be between 1 and {cfg.MAX_TREND_DAYS}."
            )
        range_start, range_end = window_ending(today, days)
    else:
        if end < start:
            raise ApiException(422, "validation_error", "end must not be before start.")
        range_start, range_end = start, end
    span = (range_end - range_start).days + 1
    if span > cfg.MAX_RANGE_DAYS:
        raise ApiException(
            422,
            "validation_error",
            f"Range too long: at most {cfg.MAX_RANGE_DAYS} days are supported.",
        )
    return ResolvedRange(
        start=range_start,
        end=range_end,
        granularity=granularity,
        buckets=bucket_labels(range_start, range_end, granularity),
    )


def in_range(sample: Sample, start: date, end: date) -> bool:
    """Whether a sample falls inside the inclusive calendar range."""
    return start <= sample.day <= end


def normalize_metric_samples(
    samples: list[Sample],
    metric_type: str,
) -> NormalizedSamples:
    """Convert a metric's samples to its canonical unit.

    ``None``/empty units are read as the canonical unit (documented); known
    alternates are converted with an exact factor; anything else is excluded
    and reported — a unit is never guessed and a value is never coerced.

    A metric with no configured canonical unit (the free-string ``metric_type``
    values such as ``weight`` or ``blood_pressure``) is passed through exactly
    as stored: the engine publishes those numbers verbatim instead of applying
    a unit rule it does not own.
    """
    if metric_type not in cfg.CANONICAL_UNITS:
        return NormalizedSamples(samples=list(samples), excluded_units=[])
    canonical = cfg.CANONICAL_UNITS[metric_type]
    factors = cfg.UNIT_FACTORS.get(metric_type, {})
    normalized: list[Sample] = []
    excluded: list[str] = []
    for sample in samples:
        unit = (sample.unit or "").strip()
        if unit in ("", canonical):
            factor = 1.0
        elif unit in factors:
            factor = factors[unit]
        else:
            excluded.append(unit or "unknown")
            continue
        normalized.append(
            Sample(measured_at=sample.measured_at, value=sample.value * factor, unit=canonical)
        )
    return NormalizedSamples(samples=normalized, excluded_units=sorted(set(excluded)))


def retain_window(samples: list[Sample], start: date, end: date) -> list[Sample]:
    """Samples inside an inclusive calendar window, in measurement order."""
    kept = [sample for sample in samples if in_range(sample, start, end)]
    kept.sort(key=lambda sample: (sample.measured_at, sample.value))
    return kept


def days_with_records(samples: list[Sample]) -> set[date]:
    """Distinct calendar days carrying at least one measurement."""
    return {sample.day for sample in samples}


def canonical_unit(metric_type: str, samples: list[Sample]) -> str | None:
    """Unit to publish for a metric.

    Known analytics metrics publish their canonical unit; anything else
    publishes the unit of the most recent stored sample (or ``None``), exactly
    as stored — no conversion happens for unknown metrics.
    """
    if metric_type in cfg.CANONICAL_UNITS:
        return cfg.CANONICAL_UNITS[metric_type] or None
    ordered = sorted(samples, key=lambda sample: (sample.measured_at, sample.value))
    return ordered[-1].unit if ordered else None


def aggregate_samples(
    samples: list[Sample],
    buckets: list[date],
    granularity: str,
) -> tuple[list[TrendPoint], list[tuple[int, float]]]:
    """Aggregate samples per bucket.

    Returns the published points (only buckets that carry data — gaps are the
    client's rendering concern) and ``(bucket_index, average)`` pairs for the
    trend fit. Bucket *index* (not a compacted counter) is used, so a gap keeps
    its real distance in time.
    """
    grouped: dict[date, list[float]] = {}
    for sample in samples:
        grouped.setdefault(bucket_of(sample.day, granularity), []).append(sample.value)
    points: list[TrendPoint] = []
    pairs: list[tuple[int, float]] = []
    for index, label in enumerate(buckets):
        values = grouped.get(label)
        if not values:
            continue
        average = round_value(mean(values))
        points.append(
            TrendPoint(
                date=label,
                avg=average,
                min=min(values),
                max=max(values),
                count=len(values),
            )
        )
        pairs.append((index, average))
    return points, pairs


def coverage(expected: int, observed: int, basis: str) -> DataCoverage:
    """Coverage ratio for a window; ``0.0`` when nothing was expected."""
    expected = max(expected, 0)
    observed = min(max(observed, 0), expected) if expected else 0
    ratio = 0.0 if expected == 0 else round_value(clamp(observed / expected))
    return DataCoverage(basis=basis, expected=expected, observed=observed, ratio=ratio)


def trend_summary(pairs: list[tuple[int, float]]) -> TrendSummary:
    """Least-squares slope over bucket averages (deterministic, gap-aware).

    Fewer than ``TREND_MIN_POINTS`` non-empty buckets means the direction is
    genuinely unknown: the result says ``insufficient_data`` instead of
    reporting a slope through two points as a trend.
    """
    reference = cfg.trend_ref()
    points_used = len(pairs)
    if points_used < cfg.TREND_MIN_POINTS:
        return TrendSummary(
            direction="insufficient_data",
            method="ols_slope",
            change=None,
            percent_change=None,
            points_used=points_used,
            algorithm=reference,
        )
    mean_index = mean([float(index) for index, _ in pairs])
    mean_value = mean([value for _, value in pairs])
    denominator = sum((index - mean_index) ** 2 for index, _ in pairs)
    numerator = sum((index - mean_index) * (value - mean_value) for index, value in pairs)
    slope = round_value(0.0 if denominator == 0 else numerator / denominator)
    span = pairs[-1][0] - pairs[0][0]
    change = round_value(slope * span)
    first = pairs[0][1]
    percent_change = round_value(100 * change / first) if first != 0 else None
    if slope > 0:
        direction: str = "increasing"
    elif slope < 0:
        direction = "decreasing"
    else:
        direction = "stable"
    return TrendSummary(
        direction=direction,  # type: ignore[arg-type]
        method="ols_slope",
        change=change,
        percent_change=percent_change,
        points_used=points_used,
        algorithm=reference,
    )


def compute_baseline(
    samples: list[Sample],
    *,
    metric_type: str,
    as_of: date,
    unit: str | None = None,
    window_days: int = cfg.BASELINE_WINDOW_DAYS,
    recent_days: int = cfg.RECENT_WINDOW_DAYS,
    min_samples: int = cfg.BASELINE_MIN_SAMPLES,
) -> BaselineRead:
    """Personal baseline from prior history (see ``prior_baseline_window``)."""
    start, end = prior_baseline_window(as_of, window_days, recent_days)
    values = [sample.value for sample in retain_window(samples, start, end)]
    stddev = sample_stddev(values)
    sufficient = len(values) >= min_samples
    return BaselineRead(
        metric_type=metric_type,
        unit=unit,
        window_days=window_days,
        sample_count=len(values),
        mean=round_value(mean(values)) if values else None,
        stddev=round_value(stddev) if stddev is not None else None,
        minimum=min(values) if values else None,
        maximum=max(values) if values else None,
        sufficient=sufficient,
        reason=None if sufficient else "insufficient_samples",
        algorithm=cfg.baseline_ref(),
    )
