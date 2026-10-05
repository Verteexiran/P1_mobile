"""Analytics contract: readiness, trends, summary, baselines, and insights.

Task A8 adds the analytics engine behind these shapes. Nothing frozen in
Task A3 changed: every A8 field is additive and optional, so an A3 client
keeps working unchanged (v1 is additive-only, ADR-0004).

Two rules shape the whole domain:

- **Deterministic** — no LLM, no randomness, no wall-clock inside the math.
  The same records plus the same algorithm version produce identical output,
  which is why every computed object carries an ``AlgorithmRef``.
- **No invented values** — a value that cannot be computed is ``null`` and
  explained (``reason`` / ``missing_components`` / ``insufficient_data``),
  never filled in with a guess.
"""

from datetime import date, datetime
from typing import Any, Literal

from pydantic import BaseModel, Field

Granularity = Literal["day", "week", "month"]
TrendDirection = Literal["increasing", "decreasing", "stable", "insufficient_data"]
ConfidenceLevel = Literal["none", "low", "medium", "high"]
ReadinessComponentKey = Literal[
    "sleep",
    "resting_heart_rate",
    "activity_balance",
    "hrv",
    "recovery",
    "completeness",
]
InsightKind = Literal[
    "above_baseline",
    "below_baseline",
    "trend",
    "missing_data",
    "coverage_change",
]
InsightSeverity = Literal["info", "attention"]


class AlgorithmRef(BaseModel):
    """Which calculation produced a result (name + immutable version)."""

    name: str = Field(description="Stable algorithm identifier, e.g. trend.ols_slope.")
    version: str = Field(description="Semantic version; bump on any math change.")


class DataCoverage(BaseModel):
    """How much of the expected input was actually present."""

    basis: str = Field(description="What was counted, e.g. buckets_with_data.")
    expected: int = Field(ge=0, description="Slots the window asked for.")
    observed: int = Field(ge=0, description="Slots that carried data.")
    ratio: float = Field(
        ge=0.0,
        le=1.0,
        description="observed / expected, 0.0 when expected is 0. Never guessed.",
    )


class TrendSummary(BaseModel):
    """Detected direction of a series (deterministic least-squares slope)."""

    direction: TrendDirection
    method: str = Field(description="Detection method, e.g. ols_slope.")
    change: float | None = Field(
        default=None,
        description="Modeled total change across the observed span, in metric units.",
    )
    percent_change: float | None = Field(
        default=None,
        description="change relative to the first bucket average; null when that is 0.",
    )
    points_used: int = Field(ge=0, description="Non-empty buckets behind the fit.")
    algorithm: AlgorithmRef


class BaselineRead(BaseModel):
    """A user's personal baseline for one metric (prior history only)."""

    metric_type: str
    unit: str | None = None
    window_days: int = Field(ge=1, description="Length of the baseline window.")
    sample_count: int = Field(ge=0)
    mean: float | None = None
    stddev: float | None = Field(
        default=None, description="Sample standard deviation; null below 2 samples."
    )
    minimum: float | None = None
    maximum: float | None = None
    sufficient: bool = Field(description="Whether enough history exists to use the baseline.")
    reason: str | None = Field(
        default=None, description="Why the baseline is not usable; null when sufficient."
    )
    algorithm: AlgorithmRef


class ReadinessComponentRead(BaseModel):
    """One readiness input: its configured weight, score, and the evidence."""

    key: ReadinessComponentKey
    weight: float = Field(ge=0.0, le=1.0, description="Configured weight (sums to 1.0).")
    score: float | None = Field(
        default=None,
        ge=0.0,
        le=100.0,
        description="Component score 0-100; null when unavailable (never guessed).",
    )
    contribution: float | None = Field(
        default=None, description="Points this component contributed to the final score."
    )
    available: bool
    reason: str | None = Field(
        default=None, description="Why the component is unavailable; null when available."
    )
    evidence: dict[str, Any] = Field(
        default_factory=dict,
        description="The exact inputs used — open object, safe to display.",
    )


class ReadinessConfidenceRead(BaseModel):
    """How much the score can be trusted (data volume + component availability)."""

    level: ConfidenceLevel
    score: float = Field(ge=0.0, le=1.0, description="Confidence index 0-1.")
    days_covered: int = Field(ge=0, description="Distinct days with data in the window.")
    sample_count: int = Field(ge=0, description="Input samples behind the components.")
    basis: str = Field(description="Formula behind the confidence index.")


class ReadinessScoreRead(BaseModel):
    """Deterministic readiness result: score, components, confidence, coverage."""

    score: float | None = Field(
        default=None,
        ge=0.0,
        le=100.0,
        description="Weighted 0-100 score; null when too little data exists.",
    )
    components: list[ReadinessComponentRead]
    confidence: ReadinessConfidenceRead
    missing_components: list[ReadinessComponentKey] = Field(
        description="Keys that could not be computed, sorted; never silently dropped."
    )
    coverage: DataCoverage
    weights: dict[str, float] = Field(
        description="Effective configured weights — one place, no hidden constants."
    )
    insufficient_data: bool = Field(
        description="True when the available weight is below the configured minimum."
    )
    algorithm: AlgorithmRef


class InsightRead(BaseModel):
    """A deterministic observation. Descriptive only — never a diagnosis."""

    kind: InsightKind
    title: str
    body: str | None = None
    severity: InsightSeverity = Field(default="info", description="UI hint: info or attention.")
    metric_type: str | None = None
    evidence: dict[str, Any] = Field(
        default_factory=dict, description="Numbers behind the observation (open object)."
    )
    algorithm: AlgorithmRef


class ReadinessResultRead(BaseModel):
    """Stored readiness snapshot (server computes; app only renders)."""

    model_config = {"from_attributes": True}

    id: int
    score: float | None = Field(default=None, description="Readiness score, 0-100 scale.")
    summary: str | None = None
    payload: dict[str, Any] | None = None
    created_at: datetime
    readiness: ReadinessScoreRead | None = Field(
        default=None, description="Typed readiness result; additive since Task A8."
    )
    observations: list[InsightRead] | None = Field(
        default=None, description="Deterministic observations; additive since Task A8."
    )


class PeriodBounds(BaseModel):
    """Calendar-day period used by trends."""

    start: date
    end: date


class TrendPoint(BaseModel):
    """One aggregated bucket inside a trend series."""

    date: date
    avg: float | None = None
    min: float | None = None
    max: float | None = None
    count: int = Field(ge=0)


class TrendSeries(BaseModel):
    """Aggregated series for a single metric_type."""

    metric_type: str
    unit: str | None = None
    period: PeriodBounds
    points: list[TrendPoint]
    granularity: Granularity = Field(
        default="day", description="Bucket size used for points; additive since Task A8."
    )
    coverage: DataCoverage | None = Field(
        default=None, description="Bucket coverage over the period; additive since Task A8."
    )
    trend: TrendSummary | None = Field(
        default=None, description="Detected trend over the period; additive since Task A8."
    )
    baseline: BaselineRead | None = Field(
        default=None, description="Personal baseline for this metric; additive since Task A8."
    )


class TrendsResponse(BaseModel):
    """One series per requested metric (server-side aggregation)."""

    series: list[TrendSeries]
    generated_at: datetime
    algorithm_version: str = Field(
        default="", description="Version of the range/aggregation pipeline (Task A8)."
    )


class SummaryMetric(BaseModel):
    """Aggregate stats for one metric inside the requested window."""

    metric_type: str
    count: int = Field(ge=0)
    first: datetime | None = None
    last: datetime | None = None
    avg: float | None = None
    min: float | None = None
    max: float | None = None
    coverage: DataCoverage | None = Field(
        default=None, description="Day coverage inside the window; additive since Task A8."
    )
    trend: TrendSummary | None = Field(
        default=None, description="Detected daily trend in the window; additive since Task A8."
    )
    baseline: BaselineRead | None = Field(
        default=None, description="Personal baseline for this metric; additive since Task A8."
    )


class SummaryPeriod(BaseModel):
    """Datetime window used by the summary endpoint."""

    start: datetime
    end: datetime


class SummaryResponse(BaseModel):
    """Compact window summary suitable for a dashboard header."""

    period: SummaryPeriod
    record_count: int = Field(ge=0)
    metrics: list[SummaryMetric]
    generated_at: datetime
    algorithm_version: str = Field(
        default="", description="Version of the aggregation pipeline (Task A8)."
    )
    coverage: DataCoverage | None = Field(
        default=None, description="Window coverage across all metrics (Task A8)."
    )
