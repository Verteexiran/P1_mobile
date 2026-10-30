"""Analytics configuration — the single source of truth for range analytics.

Nothing analytics-related is hard-coded anywhere else: every weight, window,
threshold, metric key, unit rule, and algorithm version lives here, so a
reviewer can audit the *whole* model in one screen and a change is one edit.

Algorithm versions matter for the product: derived data cites the version that
produced it, so a formula change is a version bump, never a silent re-interpretation.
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


def pipeline_ref() -> AlgorithmRef:
    """Return the range/aggregation pipeline identity."""
    return AlgorithmRef(name=PIPELINE_ALGORITHM, version=PIPELINE_VERSION)


def trend_ref() -> AlgorithmRef:
    """Return the trend-detection identity."""
    return AlgorithmRef(name=TREND_ALGORITHM, version=TREND_VERSION)


def baseline_ref() -> AlgorithmRef:
    """Return the baseline identity."""
    return AlgorithmRef(name=BASELINE_ALGORITHM, version=BASELINE_VERSION)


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

# --- Common metric keys -------------------------------------------------------
# Free-string metric_type values used by analytics and AI context.

METRIC_SLEEP: Final = "sleep"
METRIC_RESTING_HEART_RATE: Final = "resting_heart_rate"
METRIC_STEPS: Final = "steps"
METRIC_HRV: Final = "hrv"
METRIC_RECOVERY: Final = "recovery"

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
