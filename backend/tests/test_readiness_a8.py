"""Task A8: readiness scoring and insights — deterministic and versioned.

Fixed dataset (UTC, ``AS_OF`` = Sat 2026-10-10):

===================  ==========================  =========
metric               prior baseline window        recent window
===================  ==========================  =========
sleep                6 samples @ 7.0 h           4 samples @ 6.0 h
resting_heart_rate   6 samples @ 60.0 bpm        3 samples @ 66.0 bpm
steps                6 samples @ 8000 steps      3 samples @ 4000 steps
hrv                  6 samples @ 50.0 ms         3 samples @ 50.0 ms
recovery             —                            3 samples @ 4.0 (1-5 scale)
===================  ==========================  =========

Every expected number below is derived by hand from ``analytics_config`` so a
formula change shows up as a failing assertion instead of a silently different
score.
"""

from datetime import date, datetime, timedelta

from app.services import analytics_config as cfg
from app.services.analytics_math import Sample, normalize_metric_samples
from app.services.readiness import (
    COMPONENT_ORDER,
    ReadinessInputs,
    build_insights,
    compute_readiness,
    readiness_summary,
)

AS_OF = date(2026, 10, 10)

# Component scores implied by the dataset and the configured mapping rules:
# sleep (6h) -> 50, rhr (+6bpm of 10) -> 40, steps (4000/8000) -> 50,
# hrv (unchanged) -> 100, recovery (4 of 1-5) -> 75, completeness -> 64.285.
EXPECTED_COMPONENT_SCORES = {
    "sleep": 50.0,
    "resting_heart_rate": 40.0,
    "activity_balance": 50.0,
    "hrv": 100.0,
    "recovery": 75.0,
    "completeness": 64.285,
}


def _series(start: date, count: int, value: float, unit: str | None) -> list[Sample]:
    """``count`` daily samples starting at ``start`` (one per calendar day)."""
    return [
        Sample(
            measured_at=datetime.combine(start + timedelta(days=index), datetime.min.time())
            + timedelta(hours=8),
            value=value,
            unit=unit,
        )
        for index in range(count)
    ]


def _full_dataset() -> ReadinessInputs:
    """The documented dataset above, with only the recent 4 days carrying data."""
    baseline_start = date(2026, 9, 5)
    recent_start = date(2026, 10, 4)
    samples = {
        cfg.METRIC_SLEEP: _series(baseline_start, 6, 7.0, "h") + _series(recent_start, 4, 6.0, "h"),
        cfg.METRIC_RESTING_HEART_RATE: _series(baseline_start, 6, 60.0, "bpm")
        + _series(recent_start, 3, 66.0, "bpm"),
        cfg.METRIC_STEPS: _series(baseline_start, 6, 8000.0, "count")
        + _series(recent_start, 3, 4000.0, "count"),
        cfg.METRIC_HRV: _series(baseline_start, 6, 50.0, "ms")
        + _series(recent_start, 3, 50.0, "ms"),
        cfg.METRIC_RECOVERY: _series(recent_start, 3, 4.0, None),
    }
    days = {sample.measured_at.date() for group in samples.values() for sample in group}
    return ReadinessInputs(as_of=AS_OF, samples=samples, days_with_records=days)


def _by_key(result) -> dict[str, object]:
    return {component.key: component for component in result.components}


# --- The full dataset ---------------------------------------------------------


def test_component_scores_follow_the_configured_mapping_rules():
    components = _by_key(compute_readiness(_full_dataset()))
    assert [item.key for item in compute_readiness(_full_dataset()).components] == list(
        COMPONENT_ORDER
    )
    for key, expected in EXPECTED_COMPONENT_SCORES.items():
        component = components[key]
        assert component.score == expected, key
        assert component.available is True, key
        assert component.reason is None, key
        assert component.weight == cfg.READINESS_WEIGHTS[key]


def test_weighted_score_is_exact_and_contributions_sum_to_it():
    result = compute_readiness(_full_dataset())
    # 12.5 + 8.0 + 7.5 + 15.0 + 11.25 + 6.4285 = 60.6785 over an available weight of 1.0
    assert result.score == 60.6785
    assert result.insufficient_data is False
    assert result.missing_components == []
    assert round(sum(item.contribution for item in result.components), 4) == result.score


def test_coverage_and_confidence_report_what_is_actually_there():
    result = compute_readiness(_full_dataset())
    assert (result.coverage.expected, result.coverage.observed) == (14, 4)  # 4 of 14 days
    assert result.coverage.ratio == 0.2857
    assert result.coverage.basis == "calendar_days_with_records"
    assert result.confidence.score == 0.6429  # 0.5*coverage + 0.5*available weight
    assert result.confidence.level == "medium"
    assert (result.confidence.days_covered, result.confidence.sample_count) == (4, 16)


def test_weights_and_algorithm_version_are_published_with_the_result():
    result = compute_readiness(_full_dataset())
    assert result.weights == cfg.READINESS_WEIGHTS
    assert sum(result.weights.values()) == 1.0
    assert result.algorithm == cfg.readiness_ref()
    assert result.algorithm.version == cfg.READINESS_VERSION


def test_identical_input_produces_an_identical_result():
    """The determinism promise, proven on the full dataset."""
    first = compute_readiness(_full_dataset())
    second = compute_readiness(_full_dataset())
    assert first.model_dump(mode="json") == second.model_dump(mode="json")


def test_summary_is_a_deterministic_non_diagnostic_line():
    summary = readiness_summary(compute_readiness(_full_dataset()))
    assert summary == (f"Readiness {60.6785:g}/100 from 6 of 6 components (confidence: medium).")
    assert "recommend" not in summary.lower()  # observations, never prescriptions


# --- Explicit insufficiency: never invent a number ---------------------------


def test_no_records_at_all_withholds_the_score_and_says_what_is_missing():
    result = compute_readiness(ReadinessInputs(as_of=AS_OF))
    assert result.score is None
    assert result.insufficient_data is True
    assert result.missing_components == [
        "activity_balance",
        "hrv",
        "recovery",
        "resting_heart_rate",
        "sleep",
    ]
    assert result.confidence.level == "none"
    assert result.confidence.score == 0.0
    assert (result.coverage.observed, result.coverage.ratio) == (0, 0.0)
    # Completeness still reports what it knows instead of disappearing.
    assert _by_key(result)["completeness"].available is True
    assert _by_key(result)["completeness"].score == 0.0  # 0.5*no days + 0.5*no components
    summary = readiness_summary(result)
    assert summary.startswith("Not enough data")
    assert "sleep" in summary


def test_a_single_component_is_below_the_minimum_available_weight():
    """0.25 sleep + 0.10 completeness = 0.35 < 0.40 -> still withheld."""
    sleep = _series(date(2026, 10, 1), 10, 7.0, "h")
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_SLEEP: sleep},
        days_with_records={sample.measured_at.date() for sample in sleep},
    )
    result = compute_readiness(inputs)
    assert _by_key(result)["sleep"].score == 75.0  # (7 - 4) / (8 - 4) * 100
    assert result.score is None
    assert result.insufficient_data is True
    assert result.confidence.level == "none"


def test_available_weight_at_the_threshold_publishes_a_score():
    """sleep 0.25 + recovery 0.15 + completeness 0.10 = 0.50 >= 0.40."""
    recent = date(2026, 10, 4)
    sleep = _series(recent, 7, 7.0, "h")
    recovery = _series(recent, 7, 4.0, None)
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_SLEEP: sleep, cfg.METRIC_RECOVERY: recovery},
        days_with_records={sample.measured_at.date() for sample in [*sleep, *recovery]},
    )
    result = compute_readiness(inputs)
    assert result.score is not None
    assert result.insufficient_data is False
    assert result.confidence.level != "none"


def test_a_component_without_enough_baseline_is_excluded_with_a_reason():
    """Recent resting heart rate but no history -> never compared to nothing."""
    recent = _series(date(2026, 10, 4), 5, 66.0, "bpm")
    sleep = _series(date(2026, 10, 4), 7, 7.0, "h")
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_RESTING_HEART_RATE: recent, cfg.METRIC_SLEEP: sleep},
        days_with_records={sample.measured_at.date() for sample in [*recent, *sleep]},
    )
    component = _by_key(compute_readiness(inputs))["resting_heart_rate"]
    assert component.available is False
    assert component.score is None
    assert component.contribution is None
    assert component.reason == "insufficient_baseline"
    assert component.evidence["baseline_samples"] == 0
    assert component.evidence["recent_mean"] == 66.0


def test_recovery_values_outside_the_scale_are_excluded_not_clamped():
    recent = _series(date(2026, 10, 4), 3, 9.0, None)
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_RECOVERY: recent},
        days_with_records={sample.measured_at.date() for sample in recent},
    )
    component = _by_key(compute_readiness(inputs))["recovery"]
    assert component.available is False
    assert component.reason == "out_of_range"
    assert component.evidence["out_of_range_count"] == 3


def test_unsupported_units_are_reported_separately_from_missing_data():
    """The service normalizes first: unusable samples never reach the engine."""
    raw = _series(date(2026, 10, 4), 7, 7.0, "hours-of-sleep")
    normalized = normalize_metric_samples(raw, cfg.METRIC_SLEEP)
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_SLEEP: normalized.samples},
        days_with_records={sample.measured_at.date() for sample in raw},
        excluded_units={cfg.METRIC_SLEEP: normalized.excluded_units},
    )
    component = _by_key(compute_readiness(inputs))["sleep"]
    assert component.available is False
    assert component.reason == "unsupported_unit"
    assert component.evidence["excluded_units"] == ["hours-of-sleep"]


# --- Insights: deterministic observations, no diagnosis ----------------------


def test_insights_for_the_full_dataset_are_exact_and_ordered():
    inputs = _full_dataset()
    insights = build_insights(inputs, compute_readiness(inputs))

    assert [(item.kind, item.metric_type) for item in insights] == [
        ("above_baseline", cfg.METRIC_RESTING_HEART_RATE),
        ("below_baseline", cfg.METRIC_SLEEP),
        ("below_baseline", cfg.METRIC_STEPS),
        ("coverage_change", None),
    ]
    assert [item.title for item in insights[:3]] == [
        "Resting heart rate is 6 bpm above your prior 30-day baseline",
        "Sleep is 1 h below your prior 30-day baseline",
        "Activity is 4000 count below your prior 30-day baseline",
    ]
    assert insights[0].severity == "attention"  # rising resting heart rate
    assert insights[0].evidence == {
        "recent_mean": 66.0,
        "recent_samples": 3,
        "baseline_mean": 60.0,
        "baseline_samples": 6,
        "delta": 6.0,
        "relative_change": 0.1,
        "recent_window_days": cfg.RECENT_WINDOW_DAYS,
    }
    assert insights[3].evidence["recent_coverage"] == 0.5714
    assert insights[3].evidence["previous_coverage"] == 0.0
    assert insights[3].severity == "info"  # coverage improved
    assert all(item.algorithm == cfg.insight_ref() for item in insights)


def test_unchanged_metrics_produce_no_baseline_insight():
    inputs = _full_dataset()
    insights = build_insights(inputs, compute_readiness(inputs))
    assert cfg.METRIC_HRV not in {item.metric_type for item in insights}


def test_stable_directions_produce_no_trend_insight():
    """The full dataset is flat day over day, so only baseline comparisons fire."""
    inputs = _full_dataset()
    kinds = {item.kind for item in build_insights(inputs, compute_readiness(inputs))}
    assert "trend" not in kinds


def test_a_real_direction_produces_a_trend_insight():
    rising = _series(date(2026, 9, 20), 21, 55.0, "bpm") + _series(
        date(2026, 10, 4), 7, 70.0, "bpm"
    )
    sleep = _series(date(2026, 9, 20), 21, 7.0, "h") + _series(date(2026, 10, 4), 7, 7.0, "h")
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_RESTING_HEART_RATE: rising, cfg.METRIC_SLEEP: sleep},
        days_with_records={sample.measured_at.date() for sample in [*rising, *sleep]},
    )
    insights = build_insights(inputs, compute_readiness(inputs))
    trend = next(item for item in insights if item.kind == "trend")
    assert trend.metric_type == cfg.METRIC_RESTING_HEART_RATE
    assert trend.severity == "attention"
    assert trend.evidence["method"] == "ols_slope"
    assert trend.evidence["window_days"] == cfg.READINESS_WINDOW_DAYS
    assert trend.evidence["points_used"] >= 3
    assert "trending increasing" in trend.title


def test_missing_data_is_reported_as_an_observation():
    sleep = _series(date(2026, 10, 4), 7, 7.0, "h")
    recovery = _series(date(2026, 10, 4), 7, 4.0, None)
    inputs = ReadinessInputs(
        as_of=AS_OF,
        samples={cfg.METRIC_SLEEP: sleep, cfg.METRIC_RECOVERY: recovery},
        days_with_records={sample.measured_at.date() for sample in [*sleep, *recovery]},
    )
    result = compute_readiness(inputs)
    insights = build_insights(inputs, result)
    missing = [item for item in insights if item.kind == "missing_data"]
    assert len(missing) == 3  # resting_heart_rate, hrv, steps
    assert {item.metric_type for item in missing} == {
        cfg.METRIC_RESTING_HEART_RATE,
        cfg.METRIC_HRV,
        cfg.METRIC_STEPS,
    }
    assert all(item.severity == "attention" for item in missing)
    assert all("No " in item.title for item in missing)
    assert all(item.algorithm == cfg.insight_ref() for item in missing)


def test_insights_are_deterministic_and_capped():
    inputs = _full_dataset()
    result = compute_readiness(inputs)
    first = [item.model_dump(mode="json") for item in build_insights(inputs, result)]
    second = [item.model_dump(mode="json") for item in build_insights(inputs, result)]
    assert first == second
    assert len(first) <= cfg.MAX_INSIGHTS


def test_insights_never_diagnose_or_prescribe():
    """The rule set only describes the user's own numbers."""
    inputs = _full_dataset()
    forbidden = ("diagnos", "recommend", "you should", "treatment", "condition")
    for item in build_insights(inputs, compute_readiness(inputs)):
        text = f"{item.title} {item.body or ''}".lower()
        assert not any(word in text for word in forbidden), item.title


def test_a_metric_with_no_recent_data_reports_no_recent_data():
    component = _by_key(compute_readiness(ReadinessInputs(as_of=AS_OF)))["sleep"]
    assert component.reason == "no_recent_data"
    assert component.evidence == {"sample_count": 0, "excluded_units": []}
