# Analytics Engine (Task A8) — deterministic readiness, trends, summaries

Scope: how `/api/v1/analytics/*` computes what it computes, and why each rule
exists. Client contract: `docs/api/analytics.md`. Task report:
`docs/engineering/task-a8-report.md`.

## The two promises

1. **Deterministic.** The same stored records plus the same algorithm version
   produce the same analytical output — no LLM, no randomness, no wall-clock
   inside the math, no vendor-specific branching. That makes a readiness score
   explainable ("*why* 60.7?") and reproducible ("the same number again
   tomorrow"), and it makes a version bump a reviewable event.
2. **No invented values.** Anything that cannot be computed is `null` and is
   *explained* (`reason`, `missing_components`, `insufficient_data`, `null`
   statistics) instead of being filled with a plausible guess. A withheld score
   is a feature, not a failure.

## Layering

```text
api/analytics.py            thin handlers: token identity, query validation,
                            documented responses (no math, no SQL)
   └── services/analytics_service.py    windows, bounded loads, snapshot reuse
         ├── analytics_math.py   pure functions: ranges, buckets, aggregates,
         │                       coverage, trend, baseline, unit normalization
         ├── readiness.py        pure functions: components → weighted score,
         │                       confidence, insights
         └── analytics_config.py every weight, window, threshold, metric key,
                                 unit rule, and algorithm version
```

`analytics_config.py` is the single source of truth for the model: a reviewer
can audit the whole thing on one screen, and a change is one edit plus a
version bump. `analytics_math` and `readiness` import only the config, the
schemas, and the stdlib — no database, no clock, no HTTP, no model provider.
`tests/test_analytics_api_a8.py` enforces the "no LLM" rule structurally, by
parsing the import statements of all four modules.

## Determinism rules in practice

- **One rounding.** Every computed number goes through `round_value()`
  (`ROUND_DIGITS = 4`). Observed values (`min`/`max`, baseline extremes)
  publish exactly as stored.
- **Sorted everything.** Metric keys sorted in responses, components in
  `COMPONENT_ORDER`, insights by `(kind order, metric, title)`. No set or dict
  iteration order can leak into output.
- **Gap-aware trends.** The least-squares fit uses the *bucket index*, not a
  compacted counter, so a missing week keeps its real distance in time. Fewer
  than `TREND_MIN_POINTS` (3) non-empty buckets ⇒ `direction:
  "insufficient_data"` rather than a slope through two points.
- **`percent_change` is `null` when the first bucket average is 0** — never a
  division by zero, never an infinite number in JSON.
- **Timezones.** Records are stored naive UTC; query bounds are normalized to
  naive UTC (`_naive_utc`) so an offset-carrying request filters the instant
  the client actually meant, while the echoed `period` stays verbatim.
- **Wall-clock is read in exactly two places**: `generated_at` (a metadata
  timestamp the client displays as "updated") and the `as_of` anchor of a
  readiness computation. Neither participates in the analytical math; the
  snapshot fingerprint hashes only the deterministic part, so two calls a
  second apart reuse the same stored row.

## Windows

| window              | definition                                                |
| ------------------- | --------------------------------------------------------- |
| trend look-back     | `days` (1–365, default 30) calendar days ending today     |
| trend custom range  | `start`/`end` inclusive, both required together           |
| buckets             | day, ISO week (labelled by its Monday), month (labelled 1st) |
| readiness window    | `READINESS_WINDOW_DAYS = 14` days ending `as_of`          |
| recent window       | `RECENT_WINDOW_DAYS = 7` days ending the range end        |
| baseline window     | `BASELINE_WINDOW_DAYS = 30` days ending 7 days before it  |

The baseline deliberately **excludes the recent window**: comparing "now"
against a baseline that already contains "now" would damp exactly the change
## Readiness scoring

Six components, each mapped onto 0–100 by one documented rule, combined with
the configured weights (the only place weights exist):

| component            | weight | rule                                                                         |
| -------------------- | ------ | ---------------------------------------------------------------------------- |
| `sleep`              | 0.25   | linear from `SLEEP_FLOOR_HOURS` (4 h = 0) to `SLEEP_TARGET_HOURS` (8 h = 100) |
| `resting_heart_rate` | 0.20   | at/below baseline = 100, `RHR_DELTA_SPAN_BPM` (10) above = 0                 |
| `activity_balance`   | 0.15   | recent/baseline steps ratio, capped at 1 — matching your usual activity is full marks |
| `hrv`                | 0.15   | at/above baseline = 100, `HRV_DROP_SPAN_RATIO` (20 %) below = 0             |
| `recovery`           | 0.15   | linear over the self-reported 1–5 scale; out-of-range samples exclude it     |
| `completeness`       | 0.10   | `0.5 * day coverage + 0.5 * available component weight`                     |

- The total is the weighted mean of the **available** components, re-normalized
  by their available weight; `contribution` is each component's slice of that
  final score, and the contributions sum to it.
- If the available weight is below `READINESS_MIN_AVAILABLE_WEIGHT` (0.40) the
  score is **withheld**: `score: null`, `insufficient_data: true`,
  `confidence.level: "none"`, `missing_components` sorted — and the endpoint
  still answers **200**. Only an account with *no records at all* gets 404.
- `confidence.score = 0.5 * day coverage + 0.5 * available weight`, mapped to
  `low` (< 0.50) / `medium` (< 0.80) / `high`.
- A component that cannot be computed reports `available: false` with a
  machine-readable `reason` — `no_recent_data`, `unsupported_unit`,
  `insufficient_baseline`, `out_of_range`, `baseline_zero` — plus the evidence
  that led to the decision.

## Units

`metric_type` is a free string (Task A2), so units are only interpreted for the
metrics the engine owns (`CANONICAL_UNITS`):

- a missing/empty unit is read as the canonical unit (documented, not guessed);
- a documented alternate is converted by an exact factor (only `sleep`: `min` → `h`);
- any other unit is **excluded and reported** (`unsupported_unit`), never coerced;
- a metric with no configured canonical unit (`weight`, `blood_pressure`, …)
  passes through **exactly as stored** — the engine publishes those numbers
  verbatim instead of applying a unit rule it does not own.

## Coverage, trends, baselines

- `coverage(expected, observed, basis)` — `expected` counts every slot the range
  touched (days for a window, buckets for a series), `observed` counts the ones
  that carried data, `ratio` is rounded and `0.0` when nothing was expected.
  `observed` is clamped to `expected`, so the published ratio never exceeds 1.0.
- Trends: OLS slope over bucket averages ⇒ `direction`, `change` (modeled total
  change across the observed span) and `percent_change`.
- Baselines: mean, sample stddev (n−1, `null` below two samples), min/max over
  the prior window, plus `sufficient` and a `reason` when `BASELINE_MIN_SAMPLES`
  (5) is not reached. Recent-window samples never enter a baseline.

## Insights

`build_insights` produces descriptive observations only — never a diagnosis and
never a recommendation:

| kind              | fires when                                                        |
| ----------------- | ----------------------------------------------------------------- |
| `above_baseline`  | recent mean ≥ 5 % above the personal baseline                     |
| `below_baseline`  | recent mean ≥ 5 % below it                                        |
| `trend`           | the readiness window shows a real direction (≥ 3 buckets)        |
| `missing_data`    | a component could not be computed (one observation per component) |
| `coverage_change` | day coverage moved ≥ 0.25 week over week                         |

Severity is a UI hint (`info` / `attention`) derived from the metric and the
direction: a rising resting heart rate, or a falling sleep/HRV/activity value,
deserves attention. The list is sorted, capped at `MAX_INSIGHTS` (10), and
identical for identical inputs.
## Readiness snapshots (idempotent storage)

`GET /analytics/readiness/latest` is **read-through**, documented as such:

1. compute the result from the last `BASELINE_WINDOW_DAYS + RECENT_WINDOW_DAYS`
   days of the caller's records;
2. build the snapshot payload: the deterministic part (`as_of`,
   `algorithm_version`, the readiness result, the observations) plus volatile
   metadata (`generated_at`);
3. `fingerprint = sha256(canonical JSON of the deterministic part)`;
4. reuse the stored row with that fingerprint, or insert a new one.

So retries can never pile up rows, unchanged data always answers with the same
`id`/`created_at`, and a new record (or a version bump) produces exactly one new
snapshot. The unique index `(user_id, fingerprint)` plus an `IntegrityError`
recovery path makes a concurrent double computation return the existing row
instead of failing a read.

Migration `a8b7c6d5e4f3` adds `algorithm_version` and `fingerprint` to
`readiness_results` plus that unique constraint. Both columns are nullable, so
rows written before A8 stay valid (SQLite treats NULLs as distinct).

## Bounded work (ADR-0005)

- `MAX_RANGE_DAYS = 730` — a longer window is a `422`, never a truncated answer.
- `MAX_METRIC_SAMPLES = 20 000` — a window with more records than that is a
  `422` with an explicit message; the user is told to narrow the range rather
  than silently receiving statistics over a subset.
- Trends loads one metric at a time; readiness loads the single bounded window;
  summary loads the window once and slices it per metric in memory.

## Security and ownership

Identity comes only from the access token (ADR-0002). Every query in
`AnalyticsService` is scoped by the caller's `user_id`, and a token whose
account no longer exists is `401 unauthorized` rather than an empty result.
`HealthRecordRepository.list_metric_samples` / `list_window` always apply both
the user filter and a `LIMIT`, so no analytics path can load unbounded history.

## Deliberate non-goals

- **No LLM, ever.** Not for summaries, not for insights, not for readiness
  language. The strings are templates over the caller's own numbers.
- **No per-user calibration or learned thresholds.** Weights and mappings are
  fixed in the config; personal context enters only through the baseline.
- **No cross-metric correlation, anomaly detection, or risk scoring.** Out of
  scope for a first analytics engine (and a poor fit for a health app without
  clinical review).
- **No background jobs.** Snapshots are computed read-through; a scheduled
  pre-computation can be added later without changing the contract.
- **No stored history for trends/summaries.** Only readiness snapshots are
  stored, because only they are compared across time by the product.
- **No `report` integration yet.** A report may embed an analytics result later;
  the objects are already versioned for that.
the comparison is looking for.