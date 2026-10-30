"""Task A8: the three analytics endpoints over the frozen A3 contract.

The service and the pure engine are covered by ``test_analytics_math_a8``.
This file proves the HTTP layer on top of it:

- the authentication and ownership boundary (identity from the token only,
  ADR-0002) and per-user isolation of every window;
- exact aggregates on a fixed dataset, including the inclusive/exclusive window
  edges, duplicates, text-only rows, and empty windows;
- daily/weekly/monthly/custom ranges and their 422 boundary;
"""

from datetime import date, datetime, timedelta
from unittest.mock import patch

import pytest
from sqlalchemy import select

from app.core.security import create_access_token
from app.models.health import HealthRecord
from app.models.user import User
from app.services import analytics_config as cfg
from app.services.analytics_service import utc_today

TRENDS_URL = "/api/v1/analytics/trends"
SUMMARY_URL = "/api/v1/analytics/summary"

# Every analytics call needs its required query parameters, so the authentication
# tests can reach the dependency instead of failing validation first.
REQUIRED_PARAMS = {
    TRENDS_URL: {"metric_type": "weight"},
    SUMMARY_URL: {"start": "2026-10-01T00:00:00Z", "end": "2026-10-02T00:00:00Z"},
}


def _register(client, email):
    """Signup + verify a fresh account; return its auth headers."""
    from app.services.otp_providers import get_otp_provider

    assert client.post("/api/v1/auth/signup", json={"email": email, "password": "correct-horse"})
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _user_id(db, email) -> int:
    return db.scalar(select(User.id).where(User.email == email))


def _store(db, email, rows) -> None:
    """Insert raw records for ``email`` directly (fixed datasets, no HTTP sync)."""
    user_id = _user_id(db, email)
    for row in rows:
        db.add(
            HealthRecord(
                user_id=user_id,
                metric_type=row["metric_type"],
                value_num=row.get("value_num"),
                value_text=row.get("value_text"),
                unit=row.get("unit"),
                measured_at=row["measured_at"],
                source_id=None,
                source_record_id=row.get("source_record_id"),
            )
        )
    db.commit()


def _at(day, hour=8, minute=0):
    """Naive UTC datetime for ``day`` (the representation the storage layer holds)."""
    year, month, day_number = (int(part) for part in day.split("-"))
    return datetime(year, month, day_number, hour, minute)


# --- Authentication boundary -------------------------------------------------


@pytest.mark.parametrize("url", [TRENDS_URL, SUMMARY_URL])
def test_analytics_endpoints_require_a_token(client, url):
    assert client.get(url, params=REQUIRED_PARAMS[url]).status_code == 401


@pytest.mark.parametrize("url", [TRENDS_URL, SUMMARY_URL])
def test_forged_token_is_rejected(client, url):
    headers = {"Authorization": "Bearer not.a.token"}
    assert client.get(url, params=REQUIRED_PARAMS[url], headers=headers).status_code == 401


@pytest.mark.parametrize("url", [TRENDS_URL, SUMMARY_URL])
def test_token_for_a_deleted_account_is_unauthorized(client, url):
    headers = {"Authorization": f"Bearer {create_access_token(999_999, 1)}"}
    assert client.get(url, params=REQUIRED_PARAMS[url], headers=headers).status_code == 401


# --- GET /analytics/trends ----------------------------------------------------


def _weight_dataset():
    """Three daily weight readings on the three most recent days."""
    today = utc_today()
    return [
        {
            "metric_type": "weight",
            "value_num": value,
            "unit": "kg",
            "measured_at": _at((today - timedelta(days=offset)).isoformat(), 7),
        }
        for offset, value in ((2, 68.0), (1, 70.0), (0, 72.0))
    ]


def test_trends_daily_points_coverage_trend_and_baseline_are_exact(client, db):
    email = "trends-daily@example.com"
    headers = _register(client, email)
    _store(db, email, _weight_dataset())

    response = client.get(TRENDS_URL, params={"metric_type": "weight", "days": 7}, headers=headers)
    assert response.status_code == 200, response.text
    payload = response.json()

    assert payload["algorithm_version"] == cfg.PIPELINE_VERSION
    series = payload["series"][0]
    assert series["metric_type"] == "weight"
    assert series["unit"] == "kg"  # published exactly as stored for free metrics
    assert series["granularity"] == "day"
    assert series["period"] == {
        "start": (utc_today() - timedelta(days=6)).isoformat(),
        "end": utc_today().isoformat(),
    }
    assert [(point["date"], point["avg"], point["count"]) for point in series["points"]] == [
        ((utc_today() - timedelta(days=2)).isoformat(), 68.0, 1),
        ((utc_today() - timedelta(days=1)).isoformat(), 70.0, 1),
        (utc_today().isoformat(), 72.0, 1),
    ]
    # 3 of 7 daily buckets carry data; gaps are omitted, coverage is explicit.
    assert series["coverage"] == {
        "basis": "buckets_with_data",
        "expected": 7,
        "observed": 3,
        "ratio": 0.4286,
    }
    # 68 -> 70 -> 72 over bucket indices 4, 5, 6: slope 2.0, change 4.0.
    assert series["trend"]["direction"] == "increasing"
    assert series["trend"]["change"] == 4.0
    assert series["trend"]["percent_change"] == 5.8824
    assert series["trend"]["points_used"] == 3
    assert series["trend"]["algorithm"]["version"] == cfg.TREND_VERSION
    # No prior history exists for this brand-new metric.
    assert series["baseline"]["sufficient"] is False
    assert series["baseline"]["reason"] == "insufficient_samples"
    assert series["baseline"]["sample_count"] == 0
    assert series["baseline"]["mean"] is None


def test_trends_baseline_uses_prior_history_only(client, db):
    email = "trends-baseline@example.com"
    headers = _register(client, email)
    today = utc_today()
    rows = [
        {
            "metric_type": cfg.METRIC_RESTING_HEART_RATE,
            "value_num": 60.0 + index,
            "unit": "bpm",
            "measured_at": _at((today - timedelta(days=12 - index)).isoformat(), 6),
        }
        for index in range(6)
    ]  # today-12 .. today-7: exactly the baseline window
    rows.append(
        {
            "metric_type": cfg.METRIC_RESTING_HEART_RATE,
            "value_num": 70.0,
            "unit": "bpm",
            "measured_at": _at(today.isoformat(), 6),
        }
    )
    _store(db, email, rows)

    series = client.get(
        TRENDS_URL,
        params={"metric_type": cfg.METRIC_RESTING_HEART_RATE, "days": 14},
        headers=headers,
    ).json()["series"][0]

    assert series["baseline"]["sample_count"] == 6  # the recent sample is excluded
    assert series["baseline"]["sufficient"] is True
    assert series["baseline"]["mean"] == 62.5  # 60..65
    assert series["baseline"]["unit"] == "bpm"
    assert [point["count"] for point in series["points"]] == [1, 1, 1, 1, 1, 1, 1]


def test_trends_weekly_buckets_are_labelled_by_iso_monday(client, db):
    email = "trends-week@example.com"
    headers = _register(client, email)
    _store(db, email, _weight_dataset())

    series = client.get(
        TRENDS_URL,
        params={"metric_type": "weight", "days": 14, "granularity": "week"},
        headers=headers,
    ).json()["series"][0]

    # The three readings may fall in one week or two, depending on the weekday
    # they are created on, so the expectation is derived from the dates.
    window_start = utc_today() - timedelta(days=13)
    weeks_in_window = set()
    for offset in range(14):  # every bucket the requested 14-day range touches
        day = window_start + timedelta(days=offset)
        weeks_in_window.add(day - timedelta(days=day.weekday()))
    days = [utc_today() - timedelta(days=offset) for offset in (2, 1, 0)]
    weeks_with_data = {day - timedelta(days=day.weekday()) for day in days}

    assert series["granularity"] == "week"
    for point in series["points"]:
        label = date.fromisoformat(point["date"])
        assert label.weekday() == 0  # every label is an ISO Monday
        assert label in weeks_with_data
    assert sum(point["count"] for point in series["points"]) == 3
    # `expected` counts every bucket the range touches, empty ones included;
    # `observed` counts only the buckets that carry data.
    assert series["coverage"]["expected"] == len(weeks_in_window)
    assert series["coverage"]["observed"] == len(weeks_with_data)


def test_trends_monthly_buckets_are_labelled_by_month_start(client, db):
    email = "trends-month@example.com"
    headers = _register(client, email)
    today = utc_today()
    _store(
        db,
        email,
        [
            {
                "metric_type": "weight",
                "value_num": value,
                "unit": "kg",
                "measured_at": _at((today - timedelta(days=offset)).isoformat(), 7),
            }
            for offset, value in ((40, 70.0), (3, 71.0))
        ],
    )

    series = client.get(
        TRENDS_URL,
        params={
            "metric_type": "weight",
            "start": (today - timedelta(days=60)).isoformat(),
            "end": today.isoformat(),
            "granularity": "month",
        },
        headers=headers,
    ).json()["series"][0]

    assert series["granularity"] == "month"
    for point in series["points"]:
        assert point["date"].endswith("-01")  # first day of the month
    assert [point["avg"] for point in series["points"]] == [70.0, 71.0]
    assert series["coverage"]["expected"] == 3  # the three touched months


def test_trends_custom_range_replaces_the_days_look_back(client, db):
    email = "trends-custom@example.com"
    headers = _register(client, email)
    _store(db, email, _weight_dataset())

    start = (utc_today() - timedelta(days=3)).isoformat()
    end = (utc_today() - timedelta(days=1)).isoformat()
    series = client.get(
        TRENDS_URL,
        params={"metric_type": "weight", "days": 30, "start": start, "end": end},
        headers=headers,
    ).json()["series"][0]

    assert series["period"] == {"start": start, "end": end}
    assert len(series["points"]) == 2  # days=30 is ignored for an explicit range


def test_trends_for_a_metric_with_no_data_is_an_empty_but_explicit_series(client, db):
    email = "trends-empty@example.com"
    headers = _register(client, email)
    _store(db, email, _weight_dataset())

    series = client.get(TRENDS_URL, params={"metric_type": "glucose"}, headers=headers).json()[
        "series"
    ][0]

    assert series["points"] == []
    assert series["coverage"]["ratio"] == 0.0
    assert series["coverage"]["observed"] == 0
    assert series["trend"]["direction"] == "insufficient_data"
    assert series["trend"]["points_used"] == 0
    assert series["unit"] is None
    assert series["baseline"]["sufficient"] is False


def test_trends_ignores_text_only_records(client, db):
    email = "trends-text@example.com"
    headers = _register(client, email)
    today = utc_today().isoformat()
    _store(
        db,
        email,
        [
            {"metric_type": "mood", "value_text": "great", "measured_at": _at(today)},
            {"metric_type": "mood", "value_num": 4.0, "measured_at": _at(today, 9)},
        ],
    )

    series = client.get(
        TRENDS_URL, params={"metric_type": "mood", "days": 7}, headers=headers
    ).json()["series"][0]

    assert series["points"] == [
        {"date": today, "avg": 4.0, "min": 4.0, "max": 4.0, "count": 1}
    ]  # only the numeric reading is aggregated


@pytest.mark.parametrize(
    "params",
    [
        {"metric_type": "weight", "start": "2026-10-01"},  # start without end
        {"metric_type": "weight", "end": "2026-10-01"},  # end without start
        {"metric_type": "weight", "start": "2026-10-05", "end": "2026-10-01"},
        {"metric_type": "weight", "days": 0},
        {"metric_type": "weight", "days": 366},
        {"metric_type": "weight", "granularity": "hour"},
        {"metric_type": "weight", "start": "2024-01-01", "end": "2026-01-01"},
    ],
)
def test_trends_rejects_impossible_ranges_with_422(client, params):
    email = f"trends-422-{abs(hash(str(sorted(params.items())))) % 10**6}@example.com"
    headers = _register(client, email)
    assert client.get(TRENDS_URL, params=params, headers=headers).status_code == 422


def test_trends_refuses_to_compute_on_more_records_than_the_cap(client, db):
    email = "trends-cap@example.com"
    headers = _register(client, email)
    _store(db, email, _weight_dataset())
    with patch.object(cfg, "MAX_METRIC_SAMPLES", 2):
        response = client.get(TRENDS_URL, params={"metric_type": "weight"}, headers=headers)
    assert response.status_code == 422


# --- GET /analytics/summary ---------------------------------------------------

# Fixed window: start inclusive, end exclusive -> calendar days 10-01 and 10-02.
WINDOW = {"start": "2026-10-01T00:00:00Z", "end": "2026-10-03T00:00:00Z"}


def _summary_dataset():
    """Records around the fixed window, including both edges and a text row."""
    return [
        # exactly at `start` -> included
        {
            "metric_type": "weight",
            "value_num": 66.0,
            "unit": "kg",
            "measured_at": _at("2026-10-01", 0),
        },
        {
            "metric_type": "weight",
            "value_num": 68.0,
            "unit": "kg",
            "measured_at": _at("2026-10-01", 7),
        },
        {
            "metric_type": "weight",
            "value_num": 70.0,
            "unit": "kg",
            "measured_at": _at("2026-10-01", 19),
        },
        {
            "metric_type": "weight",
            "value_num": 72.0,
            "unit": "kg",
            "measured_at": _at("2026-10-02", 8),
        },
        {
            "metric_type": "sleep",
            "value_num": 7.5,
            "unit": "h",
            "measured_at": _at("2026-10-02", 9),
        },
        {"metric_type": "note", "value_text": "felt great", "measured_at": _at("2026-10-02", 10)},
        # exactly at `end` -> excluded, and one day before `start` -> excluded
        {
            "metric_type": "weight",
            "value_num": 99.0,
            "unit": "kg",
            "measured_at": _at("2026-10-03", 0),
        },
        {
            "metric_type": "weight",
            "value_num": 60.0,
            "unit": "kg",
            "measured_at": _at("2026-09-30", 12),
        },
    ]


def test_summary_aggregates_are_exact_and_edges_are_inclusive_start_exclusive_end(client, db):
    email = "summary-exact@example.com"
    headers = _register(client, email)
    _store(db, email, _summary_dataset())

    response = client.get(SUMMARY_URL, params=WINDOW, headers=headers)
    assert response.status_code == 200, response.text
    payload = response.json()

    assert payload["period"] == WINDOW  # the requested window, echoed verbatim
    assert payload["algorithm_version"] == cfg.PIPELINE_VERSION
    # Six in-window rows: four weight, one sleep, one text-only note.
    assert payload["record_count"] == 6
    assert payload["coverage"] == {
        "basis": "calendar_days_with_records",
        "expected": 2,
        "observed": 2,
        "ratio": 1.0,
    }

    metrics = {metric["metric_type"]: metric for metric in payload["metrics"]}
    assert sorted(metrics) == ["note", "sleep", "weight"]  # sorted, one entry per metric

    weight = metrics["weight"]
    assert weight["count"] == 4  # 99.0 @ end and 60.0 before start are both excluded
    assert weight["avg"] == 69.0  # (66 + 68 + 70 + 72) / 4
    assert weight["min"] == 66.0
    assert weight["max"] == 72.0
    assert weight["first"].startswith("2026-10-01T00:00:00")  # inclusive start edge
    assert weight["last"].startswith("2026-10-02T08:00:00")
    assert weight["coverage"] == {
        "basis": "calendar_days_with_records",
        "expected": 2,
        "observed": 2,
        "ratio": 1.0,
    }
    # Two daily buckets is below the three-point minimum, so no slope is claimed.
    assert weight["trend"]["direction"] == "insufficient_data"
    assert weight["trend"]["points_used"] == 2
    assert weight["baseline"]["sufficient"] is False  # no prior history in this fixture

    sleep = metrics["sleep"]
    assert (sleep["count"], sleep["avg"], sleep["min"], sleep["max"]) == (1, 7.5, 7.5, 7.5)

    note = metrics["note"]
    assert note["count"] == 1  # counted as a record ...
    assert note["avg"] is None  # ... but never aggregated as a number
    assert (note["min"], note["max"]) == (None, None)


def test_summary_counts_every_stored_record_in_the_window(client, db):
    """Equal readings from different sources stay separate records."""
    email = "summary-duplicates@example.com"
    headers = _register(client, email)
    stamp = _at("2026-10-01", 8)
    _store(
        db,
        email,
        [
            {"metric_type": "weight", "value_num": 68.0, "unit": "kg", "measured_at": stamp},
            {
                "metric_type": "weight",
                "value_num": 68.0,
                "unit": "kg",
                "measured_at": stamp,
                "source_record_id": "device-b",
            },
            {
                "metric_type": "weight",
                "value_num": 72.0,
                "unit": "kg",
                "measured_at": stamp,
                "source_record_id": "device-c",
            },
        ],
    )

    payload = client.get(SUMMARY_URL, params=WINDOW, headers=headers).json()

    assert payload["record_count"] == 3
    weight = payload["metrics"][0]
    assert weight["count"] == 3
    assert weight["avg"] == 69.3333
    assert (weight["min"], weight["max"]) == (68.0, 72.0)


def test_summary_for_an_empty_window_is_zero_not_missing(client, db):
    email = "summary-empty@example.com"
    headers = _register(client, email)
    _store(db, email, _summary_dataset())

    payload = client.get(
        SUMMARY_URL,
        params={"start": "2026-11-01T00:00:00Z", "end": "2026-11-02T00:00:00Z"},
        headers=headers,
    ).json()

    assert payload["record_count"] == 0
    assert payload["metrics"] == []
    assert payload["coverage"]["ratio"] == 0.0


def test_summary_is_scoped_to_the_calling_user(client, db):
    owner = _register(client, "summary-owner@example.com")
    other = _register(client, "summary-other@example.com")
    _store(db, "summary-owner@example.com", _summary_dataset())

    owned = client.get(SUMMARY_URL, params=WINDOW, headers=owner).json()
    foreign = client.get(SUMMARY_URL, params=WINDOW, headers=other).json()

    assert owned["record_count"] == 6
    assert foreign["record_count"] == 0  # another account's data is invisible
    assert foreign["metrics"] == []


@pytest.mark.parametrize(
    "params",
    [
        {"start": "2026-10-03T00:00:00Z", "end": "2026-10-01T00:00:00Z"},  # end before start
        {"start": "2026-10-03T00:00:00Z", "end": "2026-10-03T00:00:00Z"},  # empty window
        {"start": "2024-01-01T00:00:00Z", "end": "2026-01-01T00:00:00Z"},  # too long
        {"start": "not-a-date", "end": "2026-10-03T00:00:00Z"},  # unparsable
        {"start": "2026-10-01T00:00:00Z"},  # end is required
    ],
)
def test_summary_rejects_impossible_windows_with_422(client, params):
    email = f"summary-422-{abs(hash(str(sorted(params.items())))) % 10**6}@example.com"
    headers = _register(client, email)
    assert client.get(SUMMARY_URL, params=params, headers=headers).status_code == 422


def test_summary_accepts_offset_carrying_bounds(client, db):
    """An offset-carrying request filters the instant the client actually meant.

    ``03:00+02:00`` is 01:00 UTC and ``02:00+02:00`` is 00:00 UTC, so the
    00:00 UTC readings on 10-01 and 10-03 fall outside while the 07:00, 19:00,
    and next-day 08:00 readings fall inside.
    """
    email = "summary-offset@example.com"
    headers = _register(client, email)
    _store(db, email, _summary_dataset())

    payload = client.get(
        SUMMARY_URL,
        params={"start": "2026-10-01T03:00:00+02:00", "end": "2026-10-03T02:00:00+02:00"},
        headers=headers,
    ).json()

    assert payload["period"]["start"] == "2026-10-01T03:00:00+02:00"  # echoed verbatim
    weight = next(item for item in payload["metrics"] if item["metric_type"] == "weight")
    assert weight["count"] == 3
    assert weight["avg"] == 70.0  # (68 + 70 + 72) / 3
    assert weight["min"] == 68.0


def test_summary_refuses_to_compute_on_more_records_than_the_cap(client, db):
    email = "summary-cap@example.com"
    headers = _register(client, email)
    _store(db, email, _summary_dataset())
    with patch.object(cfg, "MAX_METRIC_SAMPLES", 3):
        response = client.get(SUMMARY_URL, params=WINDOW, headers=headers)
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"


# --- Determinism and the no-LLM boundary -------------------------------------


def test_the_analytics_modules_do_not_call_any_model_or_network_client():
    """No LLM and no HTTP client anywhere in the analytics path.

    Checked on the parsed import statements rather than on raw text, so prose in
    a docstring can never trip (or silently defeat) the guard.
    """
    import ast
    import inspect

    from app.services import analytics_config, analytics_math, analytics_service

    forbidden = {"openai", "anthropic", "httpx", "requests", "aiohttp", "urllib3", "litellm"}
    for module in (analytics_config, analytics_math, analytics_service):
        imported: set[str] = set()
        for node in ast.walk(ast.parse(inspect.getsource(module))):
            if isinstance(node, ast.Import):
                imported.update(alias.name.split(".")[0] for alias in node.names)
            elif isinstance(node, ast.ImportFrom) and node.module:
                imported.add(node.module.split(".")[0])
        assert not imported & forbidden, f"{module.__name__} imports {imported & forbidden}"
