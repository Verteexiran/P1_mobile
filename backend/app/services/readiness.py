"""Deterministic readiness engine (Task A8) — pure functions, no I/O.

Six components, each mapped onto the 0-100 scale by one documented rule, then
combined with the configured weights from ``analytics_config`` (the only place
weights exist). Nothing is invented: when an input is missing, out of range,
or lacks enough history, the component reports ``available: false`` with a
``reason`` and is excluded from the weighted mean — the total is withheld
(``insufficient_data``) rather than guessed.

Every number here is a function of ``(samples, as_of, weights, versions)``, so
an identical dataset always yields an identical result.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date, timedelta

from app.schemas.analytics import (
    InsightRead,
    ReadinessComponentRead,
    ReadinessConfidenceRead,
    ReadinessScoreRead,
)
from app.services import analytics_config as cfg
from app.services.analytics_math import (
    Sample,
    aggregate_samples,
    bucket_labels,
    canonical_unit,
    clamp,
    compute_baseline,
    coverage,
    mean,
    retain_window,
    round_value,
    trend_summary,
    window_ending,
)

COMPONENT_ORDER = (
    "sleep",
    "resting_heart_rate",
    "activity_balance",
    "hrv",
    "recovery",
    "completeness",
)

# Metric key behind each data component (completeness has no single metric).
COMPONENT_METRICS = {
    "sleep": cfg.METRIC_SLEEP,
    "resting_heart_rate": cfg.METRIC_RESTING_HEART_RATE,
    "activity_balance": cfg.METRIC_STEPS,
    "hrv": cfg.METRIC_HRV,
    "recovery": cfg.METRIC_RECOVERY,
}

DATA_COMPONENTS = tuple(COMPONENT_METRICS)

CONFIDENCE_BASIS = "0.5*calendar_day_coverage + 0.5*available_component_weight"
READINESS_COVERAGE_BASIS = "calendar_days_with_records"


@dataclass(frozen=True)
class ReadinessInputs:
    """Everything the readiness engine is allowed to look at."""

    as_of: date
    samples: dict[str, list[Sample]] = field(default_factory=dict)
    days_with_records: set[date] = field(default_factory=set)
    excluded_units: dict[str, list[str]] = field(default_factory=dict)


def readiness_lookback_window(as_of: date) -> tuple[date, date]:
    """Window that covers the readiness window and both baseline windows."""
    return window_ending(as_of, cfg.BASELINE_WINDOW_DAYS + cfg.RECENT_WINDOW_DAYS)


def _component(
    key: str,
    *,
    weights: dict[str, float],
    score: float | None,
    reason: str | None,
    evidence: dict,
) -> ReadinessComponentRead:
    """Build one component row (score ``None`` means 'not available')."""
    return ReadinessComponentRead(
        key=key,  # type: ignore[arg-type]
        weight=weights[key],
        score=score,
        contribution=None,
        available=score is not None,
        reason=reason,
        evidence=evidence,
    )


def _recent(samples: list[Sample], as_of: date) -> list[Sample]:
    """Samples inside the readiness window (inclusive of ``as_of``)."""
    return retain_window(samples, *window_ending(as_of, cfg.READINESS_WINDOW_DAYS))


def _unavailable_input_reason(excluded_units: list[str]) -> str:
    """Distinguish 'nothing arrived' from 'nothing usable arrived'."""
    return "unsupported_unit" if excluded_units else "no_recent_data"


def _sleep_component(inputs: ReadinessInputs, weights: dict[str, float]) -> ReadinessComponentRead:
    """Sleep: linear 0-100 mapping from the configured floor to the target."""
    metric = cfg.METRIC_SLEEP
    samples = _recent(inputs.samples.get(metric, []), inputs.as_of)
    excluded = inputs.excluded_units.get(metric, [])
    if not samples:
        return _component(
            "sleep",
            weights=weights,
            score=None,
            reason=_unavailable_input_reason(excluded),
            evidence={"sample_count": 0, "excluded_units": excluded},
        )
    values = [sample.value for sample in samples]
    average = round_value(mean(values))
    span = cfg.SLEEP_TARGET_HOURS - cfg.SLEEP_FLOOR_HOURS
    score = round_value(100 * clamp((average - cfg.SLEEP_FLOOR_HOURS) / span))
    return _component(
        "sleep",
        weights=weights,
        score=score,
        reason=None,
        evidence={
            "mean_hours": average,
            "sample_count": len(values),
            "window_days": cfg.READINESS_WINDOW_DAYS,
            "floor_hours": cfg.SLEEP_FLOOR_HOURS,
            "target_hours": cfg.SLEEP_TARGET_HOURS,
        },
    )


def _baseline_component(
    key: str,
    metric: str,
    mode: str,
    inputs: ReadinessInputs,
    weights: dict[str, float],
) -> ReadinessComponentRead:
    """Component comparing the recent window against prior personal history.

    ``mode`` selects the mapping: ``rhr`` (at/below baseline is best),
    ``hrv`` (at/above baseline is best), ``steps`` (matching your usual
    activity is best — more is not 'more ready').
    """
    samples = inputs.samples.get(metric, [])
    excluded = inputs.excluded_units.get(metric, [])
    recent = _recent(samples, inputs.as_of)
    if not recent:
        return _component(
            key,
            weights=weights,
            score=None,
            reason=_unavailable_input_reason(excluded),
            evidence={"sample_count": 0, "excluded_units": excluded},
        )
    recent_mean = round_value(mean([sample.value for sample in recent]))
    baseline = compute_baseline(
        samples,
        metric_type=metric,
        as_of=inputs.as_of,
        unit=canonical_unit(metric, samples),
    )
    evidence: dict = {
        "recent_mean": recent_mean,
        "recent_samples": len(recent),
        "baseline_mean": baseline.mean,
        "baseline_samples": baseline.sample_count,
        "recent_window_days": cfg.RECENT_WINDOW_DAYS,
        "baseline_window_days": cfg.BASELINE_WINDOW_DAYS,
    }
    if not baseline.sufficient or baseline.mean is None:
        return _component(
            key, weights=weights, score=None, reason="insufficient_baseline", evidence=evidence
        )
    if mode == "steps":
        if baseline.mean == 0:
            return _component(
                key, weights=weights, score=None, reason="baseline_zero", evidence=evidence
            )
        ratio = round_value(clamp(recent_mean / baseline.mean, 0.0, cfg.ACTIVITY_RATIO_CAP))
        evidence["ratio_to_baseline"] = ratio
        score = round_value(100 * ratio)
    elif mode == "hrv":
        drop = round_value((baseline.mean - recent_mean) / baseline.mean)
        evidence["relative_drop"] = drop
        evidence["span_ratio"] = cfg.HRV_DROP_SPAN_RATIO
        score = round_value(100 * (1 - clamp(drop / cfg.HRV_DROP_SPAN_RATIO)))
    else:  # rhr
        delta = round_value(recent_mean - baseline.mean)
        evidence["delta"] = delta
        evidence["span_bpm"] = cfg.RHR_DELTA_SPAN_BPM
        score = round_value(100 * (1 - clamp(delta / cfg.RHR_DELTA_SPAN_BPM)))
    return _component(key, weights=weights, score=score, reason=None, evidence=evidence)


def _recovery_component(
    inputs: ReadinessInputs, weights: dict[str, float]
) -> ReadinessComponentRead:
    """Self-reported recovery: linear mapping of the configured 1-5 scale."""
    metric = cfg.METRIC_RECOVERY
    samples = _recent(inputs.samples.get(metric, []), inputs.as_of)
    excluded = inputs.excluded_units.get(metric, [])
    if not samples:
        return _component(
            "recovery",
            weights=weights,
            score=None,
            reason=_unavailable_input_reason(excluded),
            evidence={"sample_count": 0, "excluded_units": excluded},
        )
    values = [sample.value for sample in samples]
    out_of_range = [
        value for value in values if not cfg.RECOVERY_SCALE_MIN <= value <= cfg.RECOVERY_SCALE_MAX
    ]
    if out_of_range:
        return _component(
            "recovery",
            weights=weights,
            score=None,
            reason="out_of_range",
            evidence={
                "out_of_range_count": len(out_of_range),
                "scale_min": cfg.RECOVERY_SCALE_MIN,
                "scale_max": cfg.RECOVERY_SCALE_MAX,
            },
        )
    average = round_value(mean(values))
    span = cfg.RECOVERY_SCALE_MAX - cfg.RECOVERY_SCALE_MIN
    score = round_value(100 * clamp((average - cfg.RECOVERY_SCALE_MIN) / span))
    return _component(
        "recovery",
        weights=weights,
        score=score,
        reason=None,
        evidence={
            "mean_reported": average,
            "sample_count": len(values),
            "scale_min": cfg.RECOVERY_SCALE_MIN,
            "scale_max": cfg.RECOVERY_SCALE_MAX,
        },
    )


def _completeness_component(
    inputs: ReadinessInputs,
    weights: dict[str, float],
    available_data_weight: float,
) -> ReadinessComponentRead:
    """Data completeness: day coverage blended with component availability."""
    window_start, window_end = window_ending(inputs.as_of, cfg.READINESS_WINDOW_DAYS)
    days_covered = len(
        {day for day in inputs.days_with_records if window_start <= day <= window_end}
    )
    day_ratio = round_value(clamp(days_covered / cfg.READINESS_WINDOW_DAYS))
    data_weight = sum(weights[key] for key in DATA_COMPONENTS)
    available_fraction = round_value(clamp(available_data_weight / data_weight))
    blend = cfg.COMPLETENESS_COVERAGE_WEIGHT
    score = round_value(100 * (blend * day_ratio + (1 - blend) * available_fraction))
    return _component(
        "completeness",
        weights=weights,
        score=score,
        reason=None,
        evidence={
            "days_covered": days_covered,
            "window_days": cfg.READINESS_WINDOW_DAYS,
            "day_coverage_ratio": day_ratio,
            "available_component_fraction": available_fraction,
        },
    )


def _confidence_level(index: float) -> str:
    """Map the confidence index onto the published level."""
    if index < cfg.CONFIDENCE_LOW_BELOW:
        return "low"
    if index < cfg.CONFIDENCE_MEDIUM_BELOW:
        return "medium"
    return "high"


def _data_components(
    inputs: ReadinessInputs, weights: dict[str, float]
) -> list[ReadinessComponentRead]:
    """The five data components, in the canonical order."""
    return [
        _sleep_component(inputs, weights),
        _baseline_component(
            "resting_heart_rate", cfg.METRIC_RESTING_HEART_RATE, "rhr", inputs, weights
        ),
        _baseline_component("activity_balance", cfg.METRIC_STEPS, "steps", inputs, weights),
        _baseline_component("hrv", cfg.METRIC_HRV, "hrv", inputs, weights),
        _recovery_component(inputs, weights),
    ]


def compute_readiness(
    inputs: ReadinessInputs,
    *,
    weights: dict[str, float] | None = None,
) -> ReadinessScoreRead:
    """Combine the six components into one deterministic readiness result.

    The weighted mean uses only *available* components, re-normalized by their
    weight. When less than ``READINESS_MIN_AVAILABLE_WEIGHT`` of the weight is
    available, the score is withheld (``None`` + ``insufficient_data``) and the
    missing keys are listed — the caller gets an explicit prompt, never a
    number that would be a guess.
    """
    effective = dict(sorted((weights or cfg.READINESS_WEIGHTS).items()))
    components = _data_components(inputs, effective)
    available_data_weight = sum(item.weight for item in components if item.available)
    components.append(_completeness_component(inputs, effective, available_data_weight))
    components.sort(key=lambda item: COMPONENT_ORDER.index(item.key))

    available_weight = round_value(sum(item.weight for item in components if item.available))
    insufficient = available_weight < cfg.READINESS_MIN_AVAILABLE_WEIGHT
    if insufficient:
        score: float | None = None
    else:
        weighted = sum(item.weight * item.score for item in components if item.available)
        score = round_value(clamp(weighted / available_weight, 0.0, 100.0))
        # A contribution is the component's own slice of the final 0-100 score,
        # i.e. exactly the term added in `weighted` above, re-normalized by the
        # available weight: the published contributions always sum to `score`.
        components = [
            item.model_copy(
                update={"contribution": round_value(item.weight * item.score / available_weight)}
            )
            if item.available
            else item
            for item in components
        ]

    window_start, window_end = window_ending(inputs.as_of, cfg.READINESS_WINDOW_DAYS)
    days_covered = len(
        {day for day in inputs.days_with_records if window_start <= day <= window_end}
    )
    data_coverage = coverage(cfg.READINESS_WINDOW_DAYS, days_covered, READINESS_COVERAGE_BASIS)
    sample_count = sum(
        len(_recent(inputs.samples.get(metric, []), inputs.as_of))
        for metric in COMPONENT_METRICS.values()
    )
    if insufficient:
        # The score is withheld, so confidence in it is explicitly "none":
        # the coverage and per-component evidence still describe what is known.
        confidence = ReadinessConfidenceRead(
            level="none",
            score=0.0,
            days_covered=days_covered,
            sample_count=sample_count,
            basis=CONFIDENCE_BASIS,
        )
    else:
        blend = cfg.COMPLETENESS_COVERAGE_WEIGHT
        index = round_value(blend * data_coverage.ratio + (1 - blend) * available_weight)
        confidence = ReadinessConfidenceRead(
            level=_confidence_level(index),  # type: ignore[arg-type]
            score=index,
            days_covered=days_covered,
            sample_count=sample_count,
            basis=CONFIDENCE_BASIS,
        )
    return ReadinessScoreRead(
        score=score,
        components=components,
        confidence=confidence,
        missing_components=sorted(item.key for item in components if not item.available),
        coverage=data_coverage,
        weights=effective,
        insufficient_data=insufficient,
        algorithm=cfg.readiness_ref(),
    )


def readiness_summary(result: ReadinessScoreRead) -> str:
    """Deterministic, non-diagnostic one-liner stored next to the score."""
    if result.score is None:
        missing = ", ".join(result.missing_components) or "all components"
        return f"Not enough data for a readiness score yet (missing: {missing})."
    available = sum(1 for item in result.components if item.available)
    total = len(result.components)
    return (
        f"Readiness {result.score:g}/100 from {available} of {total} components "
        f"(confidence: {result.confidence.level})."
    )


# Metrics whose recent window is compared with the personal baseline, in the
# order the observations are published, plus which direction deserves a nudge.
BASELINE_INSIGHT_METRICS = (
    cfg.METRIC_RESTING_HEART_RATE,
    cfg.METRIC_SLEEP,
    cfg.METRIC_STEPS,
    cfg.METRIC_HRV,
)
ATTENTION_ABOVE = frozenset({cfg.METRIC_RESTING_HEART_RATE})
ATTENTION_BELOW = frozenset({cfg.METRIC_SLEEP, cfg.METRIC_STEPS, cfg.METRIC_HRV})

MISSING_REASON_TEXT = {
    "no_recent_data": ("No {label} data in the last {days} days", "attention"),
    "unsupported_unit": ("{label} records use an unsupported unit", "attention"),
    "insufficient_baseline": ("Not enough history for a {label} baseline yet", "info"),
    "out_of_range": ("{label} values are outside the supported 1-5 scale", "attention"),
    "baseline_zero": ("No {label} baseline to compare against yet", "info"),
}


def _baseline_insights(inputs: ReadinessInputs) -> list[InsightRead]:
    """Observations about the recent window versus prior personal history."""
    insights: list[InsightRead] = []
    for metric in BASELINE_INSIGHT_METRICS:
        samples = inputs.samples.get(metric, [])
        recent = _recent(samples, inputs.as_of)
        if not recent:
            continue
        baseline = compute_baseline(
            samples,
            metric_type=metric,
            as_of=inputs.as_of,
            unit=canonical_unit(metric, samples),
        )
        if not baseline.sufficient or not baseline.mean:
            continue
        recent_mean = round_value(mean([sample.value for sample in recent]))
        delta = round_value(recent_mean - baseline.mean)
        relative = round_value(abs(delta) / abs(baseline.mean))
        if relative < cfg.INSIGHT_RELATIVE_THRESHOLD:
            continue
        label = cfg.METRIC_LABELS[metric]
        unit = cfg.CANONICAL_UNITS.get(metric, "") or ""
        suffix = f" {unit}" if unit else ""
        above = delta > 0
        attention = (above and metric in ATTENTION_ABOVE) or (
            not above and metric in ATTENTION_BELOW
        )
        insights.append(
            InsightRead(
                kind="above_baseline" if above else "below_baseline",
                title=(
                    f"{label} is {abs(delta):g}{suffix} "
                    f"{'above' if above else 'below'} your prior "
                    f"{baseline.window_days}-day baseline"
                ),
                body=(
                    f"Recent mean {recent_mean:g}{suffix} over {len(recent)} sample(s) vs "
                    f"baseline mean {baseline.mean:g}{suffix} over "
                    f"{baseline.sample_count} sample(s)."
                ),
                severity="attention" if attention else "info",
                metric_type=metric,
                evidence={
                    "recent_mean": recent_mean,
                    "recent_samples": len(recent),
                    "baseline_mean": baseline.mean,
                    "baseline_samples": baseline.sample_count,
                    "delta": delta,
                    "relative_change": relative,
                    "recent_window_days": cfg.RECENT_WINDOW_DAYS,
                },
                algorithm=cfg.insight_ref(),
            )
        )
    return insights


def _trend_insights(inputs: ReadinessInputs) -> list[InsightRead]:
    """Observations about a detected direction inside the readiness window."""
    start, end = window_ending(inputs.as_of, cfg.READINESS_WINDOW_DAYS)
    buckets = bucket_labels(start, end, cfg.DAY_GRANULARITY)
    insights: list[InsightRead] = []
    for metric in cfg.TREND_INSIGHT_METRICS:
        recent = retain_window(inputs.samples.get(metric, []), start, end)
        if not recent:
            continue
        _, pairs = aggregate_samples(recent, buckets, cfg.DAY_GRANULARITY)
        trend = trend_summary(pairs)
        if trend.direction not in ("increasing", "decreasing"):
            continue
        rising = trend.direction == "increasing"
        attention = (metric in ATTENTION_ABOVE and rising) or (
            metric in ATTENTION_BELOW and not rising
        )
        insights.append(
            InsightRead(
                kind="trend",
                title=(
                    f"{cfg.METRIC_LABELS[metric]} is trending {trend.direction} over the "
                    f"last {cfg.READINESS_WINDOW_DAYS} days"
                ),
                body=(
                    f"Modeled change {trend.change:g} across {trend.points_used} days "
                    f"with data (method: {trend.method})."
                ),
                severity="attention" if attention else "info",
                metric_type=metric,
                evidence={
                    "change": trend.change,
                    "percent_change": trend.percent_change,
                    "points_used": trend.points_used,
                    "method": trend.method,
                    "window_days": cfg.READINESS_WINDOW_DAYS,
                },
                algorithm=cfg.insight_ref(),
            )
        )
    return insights


def _missing_insights(inputs: ReadinessInputs, result: ReadinessScoreRead) -> list[InsightRead]:
    """One explicit observation per component that could not be computed."""
    insights: list[InsightRead] = []
    for component in result.components:
        metric = COMPONENT_METRICS.get(component.key)
        if metric is None or component.available:
            continue
        reason = component.reason or "no_recent_data"
        template, severity = MISSING_REASON_TEXT.get(reason, ("No {label} data available", "info"))
        title = template.format(label=cfg.METRIC_LABELS[metric], days=cfg.READINESS_WINDOW_DAYS)
        insights.append(
            InsightRead(
                kind="missing_data",
                title=title,
                body=f"Reason: {reason}; readiness component '{component.key}' is excluded.",
                severity=severity,  # type: ignore[arg-type]
                metric_type=metric,
                evidence={"reason": reason, "component": component.key},
                algorithm=cfg.insight_ref(),
            )
        )
    return insights


def _coverage_insight(inputs: ReadinessInputs) -> InsightRead | None:
    """Observation when day coverage changed materially week over week."""
    recent_start, recent_end = window_ending(inputs.as_of, cfg.RECENT_WINDOW_DAYS)
    previous_end = recent_start - timedelta(days=1)
    previous_start, previous_end = window_ending(previous_end, cfg.RECENT_WINDOW_DAYS)

    def _covered(start: date, end: date) -> int:
        return len({day for day in inputs.days_with_records if start <= day <= end})

    recent_ratio = round_value(_covered(recent_start, recent_end) / cfg.RECENT_WINDOW_DAYS)
    previous_ratio = round_value(_covered(previous_start, previous_end) / cfg.RECENT_WINDOW_DAYS)
    change = round_value(recent_ratio - previous_ratio)
    if abs(change) < cfg.COVERAGE_CHANGE_THRESHOLD:
        return None
    return InsightRead(
        kind="coverage_change",
        title=(
            f"Data coverage {'increased' if change > 0 else 'decreased'} from "
            f"{previous_ratio:.0%} to {recent_ratio:.0%} over the last "
            f"{2 * cfg.RECENT_WINDOW_DAYS} days"
        ),
        body="Coverage counts calendar days with at least one record.",
        severity="attention" if change < 0 else "info",
        metric_type=None,
        evidence={
            "recent_coverage": recent_ratio,
            "previous_coverage": previous_ratio,
            "change": change,
            "threshold": cfg.COVERAGE_CHANGE_THRESHOLD,
            "recent_window_days": cfg.RECENT_WINDOW_DAYS,
        },
        algorithm=cfg.insight_ref(),
    )


def build_insights(inputs: ReadinessInputs, result: ReadinessScoreRead) -> list[InsightRead]:
    """All deterministic observations for one readiness computation.

    Sorted by kind then metric so two identical datasets always produce the
    same list (no set/dict ordering leaks into the output), capped at
    ``MAX_INSIGHTS``. Observations are descriptive statements about *this
    user's own numbers* — never a diagnosis or a recommendation.
    """
    insights = [
        *_baseline_insights(inputs),
        *_trend_insights(inputs),
        *_missing_insights(inputs, result),
    ]
    coverage_change = _coverage_insight(inputs)
    if coverage_change is not None:
        insights.append(coverage_change)
    insights.sort(
        key=lambda item: (
            cfg.INSIGHT_ORDER.index(item.kind),
            item.metric_type or "",
            item.title,
        )
    )
    return insights[: cfg.MAX_INSIGHTS]
