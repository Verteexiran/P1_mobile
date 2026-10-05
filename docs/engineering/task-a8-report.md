# Task A8 Report — Analytics engine (readiness, trends, summary, insights)

Date: 2026-10-04. Environment: Windows 11, VS Code terminal (PowerShell),
Python 3.13. Read first: `docs/engineering/task-a3-report.md` (frozen contract),
`docs/api/analytics.md` (client contract), `docs/engineering/analytics.md`
(this task's design doc), `docs/adr/ADR-0002` + `ADR-0004` + `ADR-0005`.

Goal: implement the three frozen `/analytics` operations on top of the A6/A7
record paths with **deterministic, versioned analytics and no LLM** — daily,
weekly, monthly, and custom ranges, per-metric coverage, trends, personal
baselines, readiness scoring with explicit insufficient-data handling, and
deterministic insights. No frozen shape broke: every A8 field is additive and
optional (ADR-0004).

## Files created

```text
backend/app/services/analytics_config.py   weights, windows, thresholds,
                                          metric keys, unit rules, algorithm
                                          versions (single source of truth)
backend/app/services/analytics_math.py     pure math: ranges, buckets,
                                          aggregates, coverage, trend,
                                          baseline, unit normalization
backend/app/services/readiness.py          pure readiness engine + insights
backend/app/services/analytics_service.py  orchestration: windows, bounded
                                          loads, readiness snapshot reuse
backend/app/repositories/readiness_result_repository.py
                                          latest_for_user / get_by_fingerprint
                                          / create
backend/alembic/versions/a8b7c6d5e4f3_a8_readiness_snapshot_metadata.py
                                          readiness_results.algorithm_version +
                                          .fingerprint + unique
                                          (user_id, fingerprint)
backend/tests/test_analytics_math_a8.py    31 tests — pure math, exact numbers
backend/tests/test_readiness_a8.py         20 tests — readiness + insights
backend/tests/test_analytics_api_a8.py     43 tests — the three endpoints
docs/engineering/analytics.md              design doc (new)
docs/engineering/task-a8-report.md         (this report)
```

## Files changed (no new runtime dependencies)

```text
backend/app/schemas/analytics.py           additive: AlgorithmRef, DataCoverage,
                                          TrendSummary, BaselineRead,
                                          ReadinessComponentRead,
                                          ReadinessConfidenceRead,
                                          ReadinessScoreRead, InsightRead;
                                          readiness/observations/coverage/trend/
                                          baseline/granularity/algorithm_version
backend/app/models/derived.py               ReadinessResult.algorithm_version +
                                          .fingerprint
backend/app/repositories/health_record_repository.py
                                          list_metric_samples + list_window
                                          (user-scoped, always LIMIT-bounded)
backend/app/repositories/__init__.py        export ReadinessResultRepository
backend/app/services/__init__.py            export AnalyticsService
backend/app/api/analytics.py                three real handlers (no more 501) +
                                          ANALYTICS_RESPONSES (401/422) +
                                          granularity/start/end query params
backend/app/api/v1.py                       analytics router declares
                                          ANALYTICS_RESPONSES
backend/tests/contract_examples.py          8 new A8 schema examples + the A8
                                          fields added to the A3 responses
backend/tests/test_openapi_a3.py            analytics ops → IMPLEMENTED; 401 +
                                          404 (readiness) expectations
backend/tests/test_domain_a2_part1.py       alembic head → a8b7c6d5e4f3
docs/api/analytics.md                       rewritten for A8
docs/api/mobile-contract.md                 22/32 live; analytics rows ✅
docs/api/openapi-notes.md                   501 scope now devices/AI/reports
README.md                                   tasks A1–A8, migration list
docs/engineering/development.md             A8 revision + test counts
## What the engine does

- **Ranges** — `days` look-back (A3 behavior unchanged) plus an explicit
  inclusive `start`/`end`, with `day` / `week` (ISO Monday) / `month`
  granularity. Partial ranges, reversed ranges, out-of-bounds `days`, unknown
  granularity, and over-long ranges are all `422`.
- **Trends** — per-bucket avg/min/max/count, bucket coverage, and an OLS trend
  that needs ≥ 3 non-empty buckets before it claims a direction; the bucket
  *index* is used in the fit so gaps keep their real distance.
- **Baselines** — the 30 days ending 7 days before the range end (prior history
  only, so a trend is never compared against itself): mean, sample stddev,
  min/max, `sufficient`, and a `reason` when under `BASELINE_MIN_SAMPLES`.
- **Readiness** — six weighted components (sleep, resting heart rate, activity,
  HRV, self-reported recovery, completeness). The score is the weighted mean of
  the *available* components; below 40 % available weight it is **withheld**
  (`score: null`, `insufficient_data`, `missing_components`,
  `confidence: none`) and the endpoint still answers `200`. `404` means only
  "this account stored no records at all".
- **Insights** — deterministic, sorted, capped observations
  (`above_baseline`, `below_baseline`, `trend`, `missing_data`,
  `coverage_change`), descriptive only: never a diagnosis or recommendation.
- **Snapshots** — `/readiness/latest` is read-through: compute, fingerprint the
  deterministic result, reuse the stored row with that fingerprint or insert a
  new one. Repeated calls with unchanged data answer with the same `id` and
  `created_at`; new data adds exactly one new snapshot.

## Verification

| group          | what it proves                                                          |
| -------------- | ----------------------------------------------------------------------- |
| math (31)      | exact aggregates/coverage/trend/baseline numbers, bucket labels, window edges, the 422 boundary, unit conversion and exclusion |
| readiness (20) | exact component scores, weighted total, contributions summing to it, confidence, coverage, withheld score with reasons, deterministic insights |
| API (43)       | auth/ownership boundary, exact endpoint payloads, day/week/month/custom ranges, inclusive start + exclusive end, duplicates, text-only rows, offset bounds, empty windows, cap rejection, idempotent snapshots, per-user isolation, no-LLM import guard |

Quality gate:

```text
pytest                       429 passed (A7 baseline 319 + 110 A8)
ruff check app tests         clean
ruff format --check          clean
alembic upgrade head         72ffbe210b19 -> a8b7c6d5e4f3 applied
alembic heads / current      a8b7c6d5e4f3 (head)
```

Two engine defects were found *by* the new tests and fixed before this report
was written: component `contribution` was scaled 100× too large (it no longer
sums to the score's own terms), and `sample_stddev` bypassed the engine-wide
rounding. `normalize_metric_samples` was also corrected to pass metrics without
a configured canonical unit through untouched instead of excluding every
sample of them.
## Deliberately out of scope

- **No LLM** in any analytics path — enforced by an import-parsing test over
  `analytics_config`, `analytics_math`, `analytics_service`, and `readiness`.
- **No background jobs**: snapshots are computed read-through, which is what
  makes them idempotent without a scheduler.
- **No stored trend/summary history** (only readiness snapshots are persisted).
- **No correlation, anomaly detection, or risk scoring**; no per-user weight
  tuning; no medical language.
- **No changes to A6/A7 behavior**: units are still stored verbatim at
  ingestion, and the analytics conversion is confined to documented alternates.
- **No `report` integration** yet — the versioned objects are ready for it.

## Remaining follow-ups

- `readiness_results` grows one row per distinct result; a retention/compaction
  job may be wanted once a user syncs frequently.
- The readiness window (14 days) and the 0.40 minimum available weight are
  product decisions documented in `analytics_config`; changing them is a config
  edit **plus** an algorithm-version bump, and old snapshots keep citing the
  version that produced them.
- Trends supports one `metric_type` per call; a multi-metric variant would be
  additive (`series` is already a list).
- A scheduled pre-computation of readiness (instead of read-through) can be
  added without any contract change.

## Success-condition checklist

1. Deterministic, versioned analytics with **no LLM** — done (pure engines,
   `AlgorithmRef` everywhere, import-level guard test).
2. Daily/weekly/monthly/custom ranges with bounded work — done
   (`granularity`, `start`/`end`, `MAX_RANGE_DAYS`, `MAX_METRIC_SAMPLES`).
3. Baselines, coverage, trends, insights — done (config-driven, exact-number
   tests, gaps handled, < 3 buckets reported as `insufficient_data`).
4. Readiness scoring with explicit insufficient data — done (withheld score +
   `missing_components` + `confidence: none` at 200; 404 only for "no records").
5. Idempotent, reproducible readiness snapshots — done (fingerprint reuse,
   unique index, `algorithm_version` column, migration `a8b7c6d5e4f3`).
6. Frozen contract preserved (additive-only) — done (`test_contracts_a3` and
   `test_openapi_a3` green; every A8 field optional).
7. Automated tests for every rule above — done (94 new tests; suite 429 green).
8. Docs updated: `docs/api/analytics.md` (rewritten),
   `docs/engineering/analytics.md` (new), this report (new),
   `docs/api/mobile-contract.md`, `docs/api/openapi-notes.md`,
   `docs/engineering/development.md`, `README.md` — done.
9. Quality gate green — done (see above). No commit made (per instruction).
```