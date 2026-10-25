"""Analytics configuration — the single source of truth for Task A8.

Nothing analytics-related is hard-coded anywhere else: every weight, window,
threshold, metric key, unit rule, and algorithm version lives here, so a
reviewer can audit the *whole* model in one screen and a change is one edit.

Algorithm versions matter for the product: a stored readiness snapshot or a
future report cites the version that produced it, so a formula change is a
version bump, never a silent re-interpretation of old results.
"""

from __future__ import annotations

from typing import Final

from app.schemas.analytics import AlgorithmRef

# --- Algorithm identity and versions -----------------------------------------
# Bump the version whenever the corresponding math changes, in the same commit.

PIPELINE_ALGORITHM: Final = "analytics.range_pipeline"
PIPELINE_VERSION: Final = "1.0.0"

TREND_ALGORITHM: Final = "trend.ols_slope"
TREND_VERSION: Final = "1.0.0"

BASELINE_ALGORITHM: Final = "baseline.mean_sd"
BASELINE_VERSION: Final = "1.0.0"

READINESS_ALGORITHM: Final = "readiness.weighted_components"
READINESS_VERSION: Final = "1.0.0"

INSIGHT_ALGORITHM: Final = "insight.deterministic_baseline"
INSIGHT_VERSION: Final = "1.0.0"


def pipeline_ref() -> AlgorithmRef:
    """Return the range/aggregation pipeline identity."""
    return AlgorithmRef(name=PIPELINE_ALGORITHM, version=PIPELINE_VERSION)


def trend_ref() -> AlgorithmRef:
    """Return the trend-detection identity."""
    return AlgorithmRef(name=TREND_ALGORITHM, version=TREND_VERSION)


def baseline_ref() -> AlgorithmRef:
    """Return the baseline identity."""
    return AlgorithmRef(name=BASELINE_ALGORITHM, version=BASELINE_VERSION)


def readiness_ref() -> AlgorithmRef:
    """Return the readiness identity."""
    return AlgorithmRef(name=READINESS_ALGORITHM, version=READINESS_VERSION)


def insight_ref() -> AlgorithmRef:
    """Return the insight identity."""
    return AlgorithmRef(name=INSIGHT_ALGORITHM, version=INSIGHT_VERSION)


# --- Determinism --------------------------------------------------------------
# Every published number is rounded to this many decimals: identical inputs
# must serialize identically (and produce the same idempotency fingerprint).

ROUND_DIGITS: Final = 4

# --- Hard bounds (bounded work, no silent truncation) -------------------------
MAX_RANGE_DAYS: Final = 730  # longest analytics window the server will answer
MAX_METRIC_SAMPLES: Final = 20000  # samples per metric window before a 422

# --- Windows ------------------------------------------------------------------
DAY_GRANULARITY: Final = "day"
WEEK_GRANULARITY: Final = "week"
MONTH_GRANULARITY: Final = "month"
GRANULARITIES: Final = (DAY_GRANULARITY, WEEK_GRANULARITY, MONTH_GRANULARITY)

DEFAULT_TREND_DAYS: Final = 30
MAX_TREND_DAYS: Final = 365

# Trend detection needs at least this many non-empty buckets: with two points
# a "trend" would be a straight line through noise.
TREND_MIN_POINTS: Final = 3

# Public baseline: prior history only — the recent window is excluded so a
# trend is never compared against itself.
BASELINE_WINDOW_DAYS: Final = 30
RECENT_WINDOW_DAYS: Final = 7
BASELINE_MIN_SAMPLES: Final = 5

# Readiness looks at this window (calendar days, inclusive of "today").
READINESS_WINDOW_DAYS: Final = 14

# --- Metric keys the readiness engine reads -----------------------------------
# Free-string metric_type values; these are the canonical analytics keys.

METRIC_SLEEP: Final = "sleep"
METRIC_RESTING_HEART_RATE: Final = "resting_heart_rate"
METRIC_STEPS: Final = "steps"
METRIC_HRV: Final = "hrv"
METRIC_RECOVERY: Final = "recovery"

METRIC_LABELS: Final = {
    METRIC_SLEEP: "Sleep",
    METRIC_RESTING_HEART_RATE: "Resting heart rate",
    METRIC_STEPS: "Activity",
    METRIC_HRV: "HRV",
    METRIC_RECOVERY: "Self-reported recovery",
}

# Canonical unit per metric, plus the only tolerated alternates. A record in
# an unknown unit is *excluded* (and reported), never silently converted.
CANONICAL_UNITS: Final = {
    METRIC_SLEEP: "h",
    METRIC_RESTING_HEART_RATE: "bpm",
    METRIC_STEPS: "count",
    METRIC_HRV: "ms",
    METRIC_RECOVERY: "",  # dimensionless 1-5 scale
}

UNIT_FACTORS: Final = {
    METRIC_SLEEP: {"h": 1.0, "min": 1.0 / 60.0},
    METRIC_STEPS: {"count": 1.0, "steps": 1.0},
}

# --- Readiness weights (the ONE place weights exist) --------------------------
READINESS_WEIGHTS: Final = {
    "sleep": 0.25,
    "resting_heart_rate": 0.20,
    "activity_balance": 0.15,
    "hrv": 0.15,
    "recovery": 0.15,
    "completeness": 0.10,
}

# Below this available weight the total score is withheld (insufficient data).
READINESS_MIN_AVAILABLE_WEIGHT: Final = 0.40

# --- Component mappings -------------------------------------------------------
# sleep: linear from SLEEP_FLOOR_HOURS (0 points) to SLEEP_TARGET_HOURS (100).
SLEEP_FLOOR_HOURS: Final = 4.0
SLEEP_TARGET_HOURS: Final = 8.0

# resting heart rate: at or below baseline = 100; +RHR_DELTA_SPAN_BPM = 0.
RHR_DELTA_SPAN_BPM: Final = 10.0

# hrv: at or above baseline = 100; HRV_DROP_SPAN_RATIO below = 0.
HRV_DROP_SPAN_RATIO: Final = 0.20

# steps: score is the recent/baseline ratio capped at 1 (matching your usual
# activity is full marks; more is not "more ready").
ACTIVITY_RATIO_CAP: Final = 1.0

# Self-reported recovery scale (inclusive); out-of-range samples are excluded
# and reported instead of clamped.
RECOVERY_SCALE_MIN: Final = 1.0
RECOVERY_SCALE_MAX: Final = 5.0

# completeness = 0.5 * calendar-day coverage + 0.5 * available component weight.
COMPLETENESS_COVERAGE_WEIGHT: Final = 0.5

# --- Insights -----------------------------------------------------------------
# A baseline comparison needs at least this relative distance to be reported.
INSIGHT_RELATIVE_THRESHOLD: Final = 0.05
# Day-coverage change (recent window vs the prior window) worth reporting.
COVERAGE_CHANGE_THRESHOLD: Final = 0.25
# Trend insights are generated for these metrics, in this order.
TREND_INSIGHT_METRICS: Final = (METRIC_RESTING_HEART_RATE, METRIC_SLEEP)
MAX_INSIGHTS: Final = 10
INSIGHT_ORDER: Final = (
    "above_baseline",
    "below_baseline",
    "trend",
    "missing_data",
    "coverage_change",
)

# --- Confidence ---------------------------------------------------------------
CONFIDENCE_LOW_BELOW: Final = 0.50
CONFIDENCE_MEDIUM_BELOW: Final = 0.80
