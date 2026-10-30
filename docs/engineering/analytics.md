# Analytics Engine (Task A8) — deterministic trends and summaries

Scope: how `/api/v1/analytics/*` computes what it computes, and why each rule
exists. Client contract: `docs/api/analytics.md`. Task report:
`docs/engineering/task-a8-report.md`.

## The two promises

1. **Deterministic.** The same stored records plus the same algorithm version
   produce the same analytical output — no LLM, no randomness, no wall-clock
   inside the math, no vendor-specific branching, and a version bump is a
   reviewable event.
2. **No invented values.** Anything that cannot be computed is `null` and is
   *explained* (`reason`, `null` statistics) instead of being filled with a
   plausible guess.

## Layering

```text
api/analytics.py            thin handlers: token identity, query validation,
                            documented responses (no math, no SQL)
   └── services/analytics_service.py    windows and bounded loads
         ├── analytics_math.py   pure functions: ranges, buckets, aggregates,
         │                       coverage, trend, baseline, unit normalization
         └── analytics_config.py windows, metric keys, unit rules, and
                                 algorithm versions
```

`analytics_config.py` is the single source of truth for analytics limits and
algorithm versions. `analytics_math` imports only the config, schemas, and the
stdlib — no database, no clock, no HTTP, no model provider.
`tests/test_analytics_api_a8.py` enforces the "no LLM" rule structurally, by
parsing the import statements of the analytics modules.

## Determinism rules in practice

- **One rounding.** Every computed number goes through `round_value()`
  (`ROUND_DIGITS = 4`). Observed values (`min`/`max`, baseline extremes)
  publish exactly as stored.
- **Sorted everything.** Metric keys and points are sorted in responses. No
  set or dict iteration order can leak into output.
- **Gap-aware trends.** The least-squares fit uses the *bucket index*, not a
  compacted counter, so a missing week keeps its real distance in time. Fewer
  than `TREND_MIN_POINTS` (3) non-empty buckets ⇒ `direction:
  "insufficient_data"` rather than a slope through two points.
- **`percent_change` is `null` when the first bucket average is 0** — never a
  division by zero, never an infinite number in JSON.
- **Timezones.** Records are stored naive UTC; query bounds are normalized to
  naive UTC (`_naive_utc`) so an offset-carrying request filters the instant
  the client actually meant, while the echoed `period` stays verbatim.
- **Wall-clock is read only for `generated_at`**, a metadata timestamp the
  client displays as "updated"; it does not participate in the analytical math.

## Windows

| window              | definition                                                |
| ------------------- | --------------------------------------------------------- |
| trend look-back     | `days` (1–365, default 30) calendar days ending today     |
| trend custom range  | `start`/`end` inclusive, both required together           |
| buckets             | day, ISO week (labelled by its Monday), month (labelled 1st) |
| recent window       | `RECENT_WINDOW_DAYS = 7` days ending the range end        |
| baseline window     | `BASELINE_WINDOW_DAYS = 30` days ending 7 days before it  |

The baseline deliberately **excludes the recent window**: comparing "now"
against a baseline that already contains "now" would damp exactly the change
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

## Retained database table

The `ReadinessResult` model, `readiness_results` table, and their migrations
remain in place for existing data. The current API and analytics service do
not expose or write these snapshots.

## Bounded work (ADR-0005)

- `MAX_RANGE_DAYS = 730` — a longer window is a `422`, never a truncated answer.
- `MAX_METRIC_SAMPLES = 20 000` — a window with more records than that is a
  `422` with an explicit message; the user is told to narrow the range rather
  than silently receiving statistics over a subset.
- Trends loads one metric at a time; summary loads the window once and slices it per metric in memory.

## Security and ownership

Identity comes only from the access token (ADR-0002). Every query in
`AnalyticsService` is scoped by the caller's `user_id`, and a token whose
account no longer exists is `401 unauthorized` rather than an empty result.
`HealthRecordRepository.list_metric_samples` / `list_window` always apply both
the user filter and a `LIMIT`, so no analytics path can load unbounded history.

## Deliberate non-goals

- **No LLM, ever.** The server computes numeric summaries and trends only.
- **No per-user calibration or learned thresholds.** Weights and mappings are
  fixed in the config; personal context enters only through the baseline.
- **No cross-metric correlation, anomaly detection, or risk scoring.** Out of
  scope for a first analytics engine (and a poor fit for a health app without
  clinical review).
- **No background jobs or stored analytics history.** Trend and summary
  responses are computed on demand.
- **No `report` integration yet.** A report may embed an analytics result later;
  the objects are already versioned for that.
the comparison is looking for.