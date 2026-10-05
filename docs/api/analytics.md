# Analytics API — `/api/v1/analytics`

Server-computed results; the app renders, never re-interprets medically.
Overview/errors: `docs/api/mobile-contract.md`. Schemas:
`backend/app/schemas/analytics.py`. Design:
`docs/engineering/analytics.md`.

**Status:** **implemented (Task A8)** — deterministic, versioned, no LLM.
The A3 contract is unchanged: every A8 addition is a new optional field, so an
A3 client keeps working. **No endpoint returns `501` any more.**

All three endpoints require `Authorization`. Identity comes from the access
token only; every window is scoped to the caller (no `user_id` parameter, no
cross-user visibility).

## Shared conventions

| rule                | behavior                                                                |
| ------------------- | ----------------------------------------------------------------------- |
| Windows             | `days` look-back (trends) or an explicit `start`/`end` (trends, summary) |
| Boundaries          | `start` inclusive, `end` exclusive (frozen A3 rule)                       |
| Ranges              | at most `MAX_RANGE_DAYS` (730) calendar days, else `422`                 |
| Records per request | at most `MAX_METRIC_SAMPLES` (20 000), else `422` — never a silent subset |
| Missing data        | `null` plus a `reason` / `missing_components`, never a guess               |
| Versioning          | every response carries `algorithm_version`; each object an `algorithm` ref |
| Determinism         | same records + same algorithm version ⇒ identical analytical output       |

## GET `/api/v1/analytics/readiness/latest` — 200 / 404

Deterministic readiness snapshot (0–100) computed from the caller's stored
records. **Read-through:** the server computes the result, stores a snapshot,
and returns it; calling it again with unchanged data returns the *same stored
row* (same `id`, same `created_at`) instead of writing another one.

```json
{
  "id": 5,
  "score": 85.0,
  "summary": "Readiness 85/100 from 5 of 6 components (confidence: medium).",
  "payload": {"as_of": "2026-10-10", "algorithm_version": "1.0.0", "fingerprint": "..."},
  "created_at": "2026-10-10T08:00:12Z",
  "readiness": {
    "score": 85.0,
    "components": [
      {
        "key": "sleep",
        "weight": 0.25,
        "score": 75.0,
        "contribution": 18.75,
        "available": true,
        "reason": null,
        "evidence": {"mean_hours": 7.0, "sample_count": 7}
      }
    ],
    "confidence": {
      "level": "medium",
      "score": 0.93,
      "days_covered": 14,
      "sample_count": 35,
      "basis": "0.5*calendar_day_coverage + 0.5*available_component_weight"
    },
    "missing_components": ["hrv"],
    "coverage": {"basis": "calendar_days_with_records", "expected": 14, "observed": 14, "ratio": 1.0},
    "weights": {"sleep": 0.25, "resting_heart_rate": 0.2, "activity_balance": 0.15,
                "hrv": 0.15, "recovery": 0.15, "completeness": 0.1},
    "insufficient_data": false,
    "algorithm": {"name": "readiness.weighted_components", "version": "1.0.0"}
  },
  "observations": [
    {
      "kind": "below_baseline",
      "title": "Sleep is 1 h below your prior 30-day baseline",
      "body": "Recent mean 6 h over 7 sample(s) vs baseline mean 7 h over 6 sample(s).",
      "severity": "attention",
      "metric_type": "sleep",
      "evidence": {"recent_mean": 6.0, "baseline_mean": 7.0, "delta": -1.0},
      "algorithm": {"name": "insight.deterministic_baseline", "version": "1.0.0"}
    }
  ]
}
```

- `readiness.score` — weighted mean of the **available** components,
  re-normalized by their weight; `contribution` is each component's slice of
  that final score (they sum to it).
- `readiness.insufficient_data` — `true` when the available weight is below
  `READINESS_MIN_AVAILABLE_WEIGHT` (0.40). Then `score` is `null`,
  `confidence.level` is `"none"`, and `missing_components` lists what to record
  next. This is a **200**, not an error.
- `readiness.components[].available: false` — that input was missing
  (`no_recent_data`), out of the supported range (`out_of_range`), in an
  unsupported unit (`unsupported_unit`), or has no prior history to compare with
  (`insufficient_baseline`). `reason` is machine-readable; `evidence` shows the
  numbers used.
- `observations` — deterministic observations (`above_baseline`,
  `below_baseline`, `trend`, `missing_data`, `coverage_change`), sorted and
  capped. Descriptive statements about the caller's own numbers: **never a
  diagnosis or a recommendation**, so render them as-is.
- `404 not_found` — only when the account has **no records at all**. Show the
  "no readiness yet" state, not an error toast. `401` without a valid token.

## GET `/api/v1/analytics/trends` — 200

Bucketed aggregates for one metric, plus coverage, trend, and baseline.

| param         | type   | constraints                          | meaning                                       |
| ------------- | ------ | ------------------------------------ | --------------------------------------------- |
| `metric_type` | string | required, 1–64                       | e.g. `heart_rate`                             |
| `days`        | int    | 1–365, default 30                    | look-back window (ignored when `start`/`end`) |
| `granularity` | string | `day` (default) / `week` / `month`   | bucket size                                   |
| `start`       | date   | optional, inclusive                  | custom range start; requires `end`            |
| `end`         | date   | optional, inclusive                  | custom range end; requires `start`            |

```json
{
  "series": [
    {
      "metric_type": "heart_rate",
      "unit": "bpm",
      "period": {"start": "2026-09-11", "end": "2026-10-10"},
      "points": [{"date": "2026-10-10", "avg": 71.2, "min": 58.0, "max": 120.0, "count": 96}],
      "granularity": "day",
      "coverage": {"basis": "buckets_with_data", "expected": 30, "observed": 12, "ratio": 0.4},
      "trend": {
        "direction": "increasing",
        "method": "ols_slope",
        "change": 4.2,
        "percent_change": 6.1,
        "points_used": 12,
        "algorithm": {"name": "trend.ols_slope", "version": "1.0.0"}
      },
      "baseline": {
        "metric_type": "heart_rate",
        "unit": "bpm",
        "window_days": 30,
        "sample_count": 20,
        "mean": 68.1,
        "stddev": 3.4,
        "minimum": 60.0,
        "maximum": 79.0,
        "sufficient": true,
        "reason": null,
        "algorithm": {"name": "baseline.mean_sd", "version": "1.0.0"}
      }
    }
  ],
  "generated_at": "2026-10-10T08:00:12Z",
  "algorithm_version": "1.0.0"
}
```

- Buckets with no data are **omitted** from `points` (render as gaps);
  `coverage.expected` still counts every bucket the range touched.
- `granularity: "week"` labels buckets by ISO Monday, `"month"` by the first of
  the month; the first/last bucket may be partially in range.
- `trend.direction` is `"insufficient_data"` when `points_used < 3` — do not
  draw a direction arrow from two points. `percent_change` is `null` when the
  first bucket average is 0.
- `baseline` uses **prior history only** (the 30 days ending 7 days before the
  range end), so a trend is never compared against itself. `sufficient: false`
  means there is not enough history yet.
- Only numeric readings (`value_num`) are aggregated; text-only records are
  ignored here (they are still counted by `/summary`).
- `unit` — the canonical unit for known analytics metrics, otherwise the unit of
  the most recent stored sample, exactly as stored.
- Errors: `401`, `422` (missing/invalid params, a partial custom range, a range
  that is too long, too many records).

## GET `/api/v1/analytics/summary` — 200

Windowed aggregates for a dashboard header.

Query parameters: `start`, `end` — both required ISO 8601 datetimes
(`start` inclusive, `end` exclusive). Offset-carrying values are accepted and
normalized to UTC for filtering, while `period` echoes the request verbatim.

```json
{
  "period": {"start": "2026-09-26T00:00:00Z", "end": "2026-10-03T00:00:00Z"},
  "record_count": 140,
  "metrics": [
    {
      "metric_type": "weight",
      "count": 14,
      "first": "2026-09-26T07:10:00Z",
      "last": "2026-10-02T07:05:00Z",
      "avg": 68.4,
      "min": 67.9,
      "max": 69.1,
      "coverage": {"basis": "calendar_days_with_records", "expected": 7, "observed": 6, "ratio": 0.8571},
      "trend": {"direction": "decreasing", "change": -0.8, "percent_change": -1.2,
                "points_used": 6, "algorithm": {"name": "trend.ols_slope", "version": "1.0.0"}},
      "baseline": {"metric_type": "weight", "unit": "kg", "window_days": 30, "sample_count": 9,
                   "mean": 69.2, "stddev": 0.6, "minimum": 68.1, "maximum": 70.4,
                   "sufficient": true, "reason": null,
                   "algorithm": {"name": "baseline.mean_sd", "version": "1.0.0"}}
    }
  ],
  "generated_at": "2026-10-03T08:00:12Z",
  "algorithm_version": "1.0.0",
  "coverage": {"basis": "calendar_days_with_records", "expected": 7, "observed": 6, "ratio": 0.8571}
}
```

- `metrics` contains only metrics present in the window, sorted by
  `metric_type`.
- `record_count` counts **every** record in the window, including text-only
  rows; `avg`/`min`/`max` are `null` for those metrics (never `0`).
- `first`/`last` are the earliest/latest `measured_at` of that metric in the
  window.
- The top-level `coverage` spans all metrics; each metric also carries its own
  day coverage, daily trend, and personal baseline.
- Errors: `401`, `422` (`end` must be after `start`, unparsable values, a range
  that is too long, too many records).

## Client checklist

- [ ] Handle empty states: `404` on readiness, empty `points`/`metrics`, and a
      `score: null` with `insufficient_data: true` (show what to record next,
      not an error).
- [ ] Ignore unknown keys in `payload`, `evidence`, and any new response field —
      additive-only v1 (ADR-0004).
- [ ] Never compute or display medical diagnoses from these numbers; display the
      server's `summary` text and `observations` as-is.
- [ ] Cache the last response for offline rendering; tag it with `generated_at`
      (a metadata timestamp, not a measurement time) and `algorithm_version`.
