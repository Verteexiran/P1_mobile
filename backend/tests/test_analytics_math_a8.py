"""Task A8: deterministic analytics math — pure functions, exact numbers.

Every assertion below is a hand-computed value for a fixed dataset, because
the product promise is "same inputs + same algorithm version = same output".
These tests touch no database, no clock, and no HTTP: the engine is a pure
function of its arguments, and this is where that is proven.

Fixed calendar anchors used throughout (UTC):

- ``TODAY`` = Sat 2026-10-10
- readiness window (14d)      = 2026-09-27 .. 2026-10-10
- recent window (7d)          = 2026-10-04 .. 2026-10-10
- prior baseline window (30d) = 2026-09-04 .. 2026-10-03
"""

from datetime import date, datetime, timedelta

import pytest

from app.core.errors import ApiException
from app.services import analytics_config as cfg
from app.services.analytics_math import (
    Sample,
    aggregate_samples,
    bucket_labels,
    bucket_of,
    canonical_unit,
    compute_baseline,
    coverage,
    days_with_records,
    in_range,
    mean,
    next_month_start,
    normalize_metric_samples,
    prior_baseline_window,
    resolve_range,
    retain_window,
    round_value,
    sample_stddev,
    trend_summary,
    window_ending,
)

TODAY = date(2026, 10, 10)


def _sample(day: date, value: float, unit: str | None = None, hour: int = 8) -> Sample:
    """One fixed measurement on ``day`` (naive UTC, exactly as stored)."""
    return Sample(measured_at=datetime(day.year, day.month, day.day, hour), value=value, unit=unit)


def _status(exception: ApiException) -> int:
    return exception.status_code


# --- Calendar helpers --------------------------------------------------------


def test_window_ending_is_inclusive_and_counts_days():
    assert window_ending(TODAY, 1) == (TODAY, TODAY)
    assert window_ending(TODAY, 7) == (date(2026, 10, 4), date(2026, 10, 10))
    assert window_ending(TODAY, 14) == (date(2026, 9, 27), date(2026, 10, 10))


def test_prior_baseline_window_excludes_the_recent_days():
    """A baseline never contains "now" — otherwise a trend cancels itself out."""
    assert prior_baseline_window(TODAY) == (date(2026, 9, 4), date(2026, 10, 3))
    start, end = prior_baseline_window(TODAY)
    assert end < date(2026, 10, 4)  # the 7 recent days are excluded
    assert (end - start).days + 1 == cfg.BASELINE_WINDOW_DAYS


def test_bucket_of_labels_weeks_by_monday_and_months_by_first():
    assert bucket_of(date(2026, 10, 1), cfg.DAY_GRANULARITY) == date(2026, 10, 1)
    # 2026-10-01 is a Thursday; its ISO week starts Monday 2026-09-28.
    assert bucket_of(date(2026, 10, 1), cfg.WEEK_GRANULARITY) == date(2026, 9, 28)
    assert bucket_of(date(2026, 10, 1), cfg.MONTH_GRANULARITY) == date(2026, 10, 1)


def test_bucket_of_rejects_an_unknown_granularity():
    with pytest.raises(ApiException) as excinfo:
        bucket_of(TODAY, "hour")
    assert _status(excinfo.value) == 422
    assert "hour" in excinfo.value.message


def test_bucket_labels_cover_partial_edge_buckets():
    """The first/last weekly and monthly bucket may be partially in range."""
    assert bucket_labels(date(2026, 10, 1), date(2026, 10, 31), cfg.WEEK_GRANULARITY) == [
        date(2026, 9, 28),
        date(2026, 10, 5),
        date(2026, 10, 12),
        date(2026, 10, 19),
        date(2026, 10, 26),
    ]
    assert bucket_labels(date(2026, 9, 15), date(2026, 11, 2), cfg.MONTH_GRANULARITY) == [
        date(2026, 9, 1),
        date(2026, 10, 1),
        date(2026, 11, 1),
    ]
    assert bucket_labels(TODAY, TODAY, cfg.DAY_GRANULARITY) == [TODAY]


def test_next_month_start_crosses_the_year_boundary():
    assert next_month_start(date(2026, 12, 5)) == date(2027, 1, 1)
    assert next_month_start(date(2026, 10, 31)) == date(2026, 11, 1)


# --- Range resolution and its 422 boundary -----------------------------------


def test_days_look_back_window_matches_the_frozen_a3_default():
    resolved = resolve_range(today=TODAY, days=30)
    assert (resolved.start, resolved.end) == (date(2026, 9, 11), TODAY)
    assert resolved.granularity == cfg.DAY_GRANULARITY
    assert len(resolved.buckets) == 30


def test_custom_range_is_inclusive_on_both_ends():
    resolved = resolve_range(today=TODAY, start=date(2026, 10, 1), end=date(2026, 10, 3))
    assert (resolved.start, resolved.end) == (date(2026, 10, 1), date(2026, 10, 3))
    assert resolved.buckets == [date(2026, 10, 1), date(2026, 10, 2), date(2026, 10, 3)]


@pytest.mark.parametrize(
    "kwargs",
    [
        {"days": 0},
        {"days": cfg.MAX_TREND_DAYS + 1},
        {"granularity": "hour"},
        {"start": date(2026, 10, 1)},
        {"end": date(2026, 10, 1)},
        {"start": date(2026, 10, 3), "end": date(2026, 10, 1)},
        {"start": date(2024, 1, 1), "end": TODAY},  # beyond MAX_RANGE_DAYS
    ],
)
def test_impossible_ranges_are_422_never_silently_adjusted(kwargs):
    with pytest.raises(ApiException) as excinfo:
        resolve_range(today=TODAY, **kwargs)
    assert _status(excinfo.value) == 422


# --- Aggregation, coverage, and trend detection ------------------------------


def test_aggregate_samples_returns_points_and_bucket_index_pairs():
    samples = [
        _sample(date(2026, 10, 1), 60.0),
        _sample(date(2026, 10, 1), 80.0),
        _sample(date(2026, 10, 3), 40.0),
    ]
    buckets = bucket_labels(date(2026, 10, 1), date(2026, 10, 3), cfg.DAY_GRANULARITY)
    points, pairs = aggregate_samples(samples, buckets, cfg.DAY_GRANULARITY)

    assert [(point.date, point.count) for point in points] == [
        (date(2026, 10, 1), 2),
        (date(2026, 10, 3), 1),
    ]
    assert points[0].avg == 70.0  # (60 + 80) / 2
    assert points[0].min == 60.0  # observed values publish exactly as stored
    assert points[0].max == 80.0
    assert points[1].avg == 40.0
    # Pairs keep the *bucket index*, so the 2026-10-02 gap keeps its distance.
    assert pairs == [(0, 70.0), (2, 40.0)]


def test_aggregate_samples_omits_empty_buckets_and_weekly_groups_by_iso_monday():
    samples = [
        _sample(date(2026, 10, 1), 10.0),  # Thursday -> bucket 2026-09-28
        _sample(date(2026, 10, 3), 30.0),  # Saturday -> same ISO week
        _sample(date(2026, 10, 6), 50.0),  # Tuesday  -> bucket 2026-10-05
    ]
    buckets = bucket_labels(date(2026, 10, 1), date(2026, 10, 6), cfg.WEEK_GRANULARITY)
    points, _ = aggregate_samples(samples, buckets, cfg.WEEK_GRANULARITY)
    assert [(point.date, point.avg, point.count) for point in points] == [
        (date(2026, 9, 28), 20.0, 2),
        (date(2026, 10, 5), 50.0, 1),
    ]


def test_coverage_never_reports_more_observed_than_expected():
    assert coverage(14, 4, "days").ratio == round_value(4 / 14)
    assert coverage(0, 0, "days").ratio == 0.0  # nothing expected, not a division error
    full = coverage(7, 7, "days")
    assert (full.expected, full.observed, full.ratio) == (7, 7, 1.0)
    clamped = coverage(7, 9, "days")
    assert (clamped.expected, clamped.observed, clamped.ratio) == (7, 7, 1.0)
    assert coverage(7, 0, "days").observed == 0


def test_trend_detection_reports_direction_change_and_percent():
    rising = trend_summary([(0, 1.0), (1, 2.0), (2, 3.0)])
    assert rising.direction == "increasing"
    assert rising.change == 2.0  # slope 1.0 over the 2-unit span
    assert rising.percent_change == 200.0
    assert rising.points_used == 3
    assert rising.method == "ols_slope"
    assert rising.algorithm == cfg.trend_ref()

    falling = trend_summary([(0, 3.0), (1, 2.0), (2, 1.0)])
    assert (falling.direction, falling.change, falling.percent_change) == (
        "decreasing",
        -2.0,
        round_value(100 * -2.0 / 3.0),
    )

    flat = trend_summary([(0, 5.0), (1, 5.0), (2, 5.0)])
    assert (flat.direction, flat.change, flat.percent_change) == ("stable", 0.0, 0.0)


def test_trend_needs_three_buckets_before_it_reports_a_direction():
    too_few = trend_summary([(0, 1.0), (1, 9.0)])
    assert too_few.direction == "insufficient_data"
    assert too_few.change is None
    assert too_few.percent_change is None
    assert too_few.points_used == 2


def test_trend_percent_change_is_null_when_the_first_value_is_zero():
    zero_start = trend_summary([(0, 0.0), (1, 5.0), (2, 10.0)])
    assert zero_start.direction == "increasing"
    assert zero_start.percent_change is None  # never divides by zero


def test_trend_keeps_gap_distance_in_time():
    """A two-step rise spread over a 10-bucket span has half the slope."""
    packed = trend_summary([(0, 1.0), (1, 2.0), (2, 3.0)])
    spread = trend_summary([(0, 1.0), (5, 2.0), (10, 3.0)])
    assert packed.change == 2.0  # slope 1.0 over the 2-unit span
    assert spread.change == 2.0  # slope 0.2 over the same 10-unit span
    assert spread.percent_change == 200.0
    assert spread.direction == "increasing"


# --- Unit normalization -------------------------------------------------------


def test_sleep_in_minutes_is_converted_and_unknown_units_are_excluded():
    samples = [
        _sample(date(2026, 10, 1), 450.0, "min"),  # 7.5 h
        _sample(date(2026, 10, 2), 8.0, "h"),  # already canonical
        _sample(date(2026, 10, 3), 7.0, None),  # missing unit reads as canonical
        _sample(date(2026, 10, 4), 700.0, "slept"),  # unknown -> excluded
    ]
    result = normalize_metric_samples(samples, cfg.METRIC_SLEEP)
    assert [sample.value for sample in result.samples] == [7.5, 8.0, 7.0]
    assert {sample.unit for sample in result.samples} == {"h"}
    assert result.excluded_units == ["slept"]


def test_unknown_metrics_are_never_converted():
    samples = [_sample(date(2026, 10, 1), 120.0, "mmHg")]
    result = normalize_metric_samples(samples, "blood_pressure")
    assert [sample.value for sample in result.samples] == [120.0]
    assert result.excluded_units == []


def test_canonical_unit_is_the_configured_one_for_known_metrics():
    assert canonical_unit(cfg.METRIC_SLEEP, []) == "h"
    assert canonical_unit(cfg.METRIC_RESTING_HEART_RATE, []) == "bpm"
    assert canonical_unit(cfg.METRIC_RECOVERY, []) is None  # dimensionless
    # Unknown metrics publish the most recent stored unit, exactly as stored.
    assert canonical_unit("weight", [_sample(date(2026, 10, 1), 68.0, "kg")]) == "kg"
    assert canonical_unit("weight", []) is None


# --- Window filtering and baselines ------------------------------------------


def test_retain_window_is_inclusive_and_deterministic_in_order():
    samples = [
        _sample(date(2026, 10, 3), 3.0),
        _sample(date(2026, 10, 1), 1.0),
        _sample(date(2026, 9, 30), 0.5),
        _sample(date(2026, 10, 1), 2.0, hour=9),
    ]
    kept = retain_window(samples, date(2026, 10, 1), date(2026, 10, 3))
    assert [sample.value for sample in kept] == [1.0, 2.0, 3.0]
    assert in_range(_sample(date(2026, 10, 3), 1.0), date(2026, 10, 1), date(2026, 10, 3))
    assert not in_range(_sample(date(2026, 10, 4), 1.0), date(2026, 10, 1), date(2026, 10, 3))
    assert days_with_records(samples) == {date(2026, 9, 30), date(2026, 10, 1), date(2026, 10, 3)}


def test_baseline_uses_prior_history_only_and_reports_exact_statistics():
    history = [
        _sample(date(2026, 9, 4) + timedelta(days=index), 60.0 + index) for index in range(6)
    ]
    recent = [_sample(date(2026, 10, 4) + timedelta(days=index), 99.0) for index in range(3)]

    baseline = compute_baseline([*history, *recent], metric_type="resting_heart_rate", as_of=TODAY)
    assert baseline.sample_count == 6  # the three recent samples are NOT in the baseline
    assert baseline.mean == 62.5  # 60..65
    assert baseline.minimum == 60.0
    assert baseline.maximum == 65.0
    assert baseline.window_days == cfg.BASELINE_WINDOW_DAYS
    assert baseline.sufficient is True
    assert baseline.reason is None
    assert baseline.stddev == round_value(sample_stddev([60.0, 61.0, 62.0, 63.0, 64.0, 65.0]))
    assert baseline.algorithm == cfg.baseline_ref()


def test_baseline_below_the_minimum_states_why_instead_of_guessing():
    samples = [_sample(date(2026, 9, 10) + timedelta(days=index), 60.0) for index in range(4)]
    baseline = compute_baseline(samples, metric_type="resting_heart_rate", as_of=TODAY)
    assert baseline.sample_count == 4
    assert baseline.sufficient is False
    assert baseline.reason == "insufficient_samples"
    assert baseline.mean == 60.0  # the number is still reported, but flagged


def test_baseline_with_no_history_reports_nulls_not_zeroes():
    baseline = compute_baseline([], metric_type="sleep", as_of=TODAY)
    assert baseline.sample_count == 0
    assert (baseline.mean, baseline.stddev, baseline.minimum, baseline.maximum) == (
        None,
        None,
        None,
        None,
    )
    assert baseline.sufficient is False
    assert baseline.reason == "insufficient_samples"


def test_sample_stddev_needs_two_samples():
    assert sample_stddev([5.0]) is None
    assert sample_stddev([4.0, 6.0]) == round_value(2**0.5)  # engine-wide rounding


def test_mean_and_rounding_are_the_engine_wide_conventions():
    assert mean([1.0, 2.0, 4.0]) == pytest.approx(7 / 3)
    assert round_value(1 / 3) == 0.3333
    assert round_value(2.0, digits=2) == 2.0
