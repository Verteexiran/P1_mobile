"""Task A10: reports over the frozen A3 contract.

Reports are deterministic, versioned, and model-independent:

- every number in the structured payload comes from the A8 analytics engine
  (the AI narrative may quote those numbers, never author them);
- the body is factual Markdown â€” facts only, no diagnosis, no invented values;
- one row per ``(user, key)``: re-requesting regenerates it, never duplicates;
- windows are validated (partial/reversed/over-long are explicit 422s) and
  hard-bounded so a report never becomes an unbounded scan.
"""

from datetime import UTC, datetime, timedelta

from sqlalchemy import select

from app.core.security import create_access_token
from app.models.health import HealthRecord
from app.models.user import User
from app.services import analytics_config as cfg
from app.services.ai_contract import CONTRACT_VERSION
from app.services.analytics_service import utc_today

REPORTS_URL = "/api/v1/reports"
SUMMARY_URL = "/api/v1/analytics/summary"

METADATA_KEYS = {"id", "key", "title", "status", "created_at", "updated_at"}
READ_KEYS = METADATA_KEYS | {"body", "payload"}
PAYLOAD_KEYS = {
    "key",
    "period",
    "record_count",
    "metrics",
    "readiness",
    "readiness_notes",
    "coverage",
    "sources",
    "limitations",
    "algorithm",
    "analytics_algorithm",
    "ai_contract_version",
}
METRIC_BLOCK_KEYS = {
    "metric_type",
    "unit",
    "count",
    "avg",
    "min",
    "max",
    "first",
    "last",
    "coverage",
    "trend",
    "baseline",
    "chart",
}
CHART_POINT_KEYS = {"date", "avg", "min", "max", "count"}


def _register(client, email, display_name=None):
    """Signup + verify a fresh account; return the tokens and auth headers."""
    from app.services.otp_providers import get_otp_provider

    payload = {"email": email, "password": "correct-horse"}
    if display_name is not None:
        payload["display_name"] = display_name
    assert client.post("/api/v1/auth/signup", json=payload).status_code == 201
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return tokens, {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _user_id(db, email) -> int:
    return db.scalar(select(User.id).where(User.email == email))


def _store(db, email, rows) -> None:
    """Insert raw records for ``email`` directly (fixed datasets, no HTTP)."""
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
            )
        )
    db.commit()


def _at(day: str, hour: int = 8) -> datetime:
    """Naive UTC datetime for ``day`` (the representation storage holds)."""
    year, month, day_number = (int(part) for part in day.split("-"))
    return datetime(year, month, day_number, hour)


# --- Generation and retrieval ------------------------------------------------


def test_request_returns_ready_metadata(client):
    _, headers = _register(client, "gen@example.com")
    response = _request(client, headers, "weekly_summary")
    assert response.status_code == 202, response.text
    payload = response.json()
    assert set(payload) == METADATA_KEYS
    assert payload["key"] == "weekly_summary"
    assert payload["title"] == "weekly_summary"  # defaults to the key
    assert payload["status"] == "ready"  # generated synchronously
    assert payload["created_at"] and payload["updated_at"]


def test_retrieve_returns_body_and_structured_payload(client):
    _, headers = _register(client, "retrieve@example.com")
    created = _request(client, headers, "weekly_summary", title="Week 40").json()
    response = client.get(f"{REPORTS_URL}/{created['id']}", headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert set(payload) == READ_KEYS
    assert payload["status"] == "ready" and payload["title"] == "Week 40"

    body = payload["body"]
    assert body and body.startswith("# Weekly Summary")
    assert "بازه:" in body and "رکوردهای ذخیره شده در این بازه:" in body

    report = payload["payload"]
    assert set(report) == PAYLOAD_KEYS
    assert report["key"] == "weekly_summary"
    assert set(report["period"]) == {"start", "end"}
    assert report["record_count"] == 0 and report["metrics"] == []
    assert report["coverage"]["ratio"] == 0.0  # empty window: observed/expected
    assert any("not a medical diagnosis" in item for item in report["limitations"])


def test_payload_carries_algorithm_references(client):
    _, headers = _register(client, "algorithms@example.com")
    report = _request(client, headers, "weekly_summary").json()
    full = client.get(f"{REPORTS_URL}/{report['id']}", headers=headers).json()["payload"]
    assert full["algorithm"] == {"name": "report.structured_payload", "version": "1.0.0"}
    assert full["analytics_algorithm"] == {
        "name": cfg.PIPELINE_ALGORITHM,
        "version": cfg.PIPELINE_VERSION,
    }
    assert full["ai_contract_version"] == CONTRACT_VERSION


def test_empty_account_withholds_readiness_but_explains_it(client):
    _, headers = _register(client, "emptyreport@example.com")
    report = _request(client, headers, "weekly_summary").json()
    full = client.get(f"{REPORTS_URL}/{report['id']}", headers=headers).json()["payload"]
    assert full["readiness"] is None  # no records at all: 404 inside generation
    assert full["readiness_notes"]  # ... and the report says why, not silently
    body = client.get(f"{REPORTS_URL}/{report['id']}", headers=headers).json()["body"]
    assert "readiness" not in body.lower() and "Missing components" not in body


def test_payload_numbers_match_the_analytics_engine(client, db):
    """The report is a projection of A8 output â€” same numbers, same window."""
    _, headers = _register(client, "numbers@example.com")
    _store(
        db,
        "numbers@example.com",
        [
            {
                "metric_type": "weight",
                "value_num": 70.0,
                "unit": "kg",
                "measured_at": _at("2026-09-27"),
            },
            {
                "metric_type": "weight",
                "value_num": 71.0,
                "unit": "kg",
                "measured_at": _at("2026-09-29"),
            },
            {
                "metric_type": "weight",
                "value_num": 72.0,
                "unit": "kg",
                "measured_at": _at("2026-10-01"),
            },
        ],
    )
    created = _request(
        client,
        headers,
        "custom_range",
        params={"start": "2026-09-26", "end": "2026-10-02"},
    ).json()
    report = client.get(f"{REPORTS_URL}/{created['id']}", headers=headers).json()["payload"]

    assert report["period"] == {"start": "2026-09-26", "end": "2026-10-02"}
    assert report["record_count"] == 3
    assert report["sources"] == []  # raw rows carry no source: inner join drops them

    summary = client.get(
        SUMMARY_URL,
        params={
            "start": "2026-09-26T00:00:00Z",
            "end": "2026-10-03T00:00:00Z",
        },
        headers=headers,
    ).json()
    metric = report["metrics"][0]
    assert set(metric) == METRIC_BLOCK_KEYS
    assert metric["metric_type"] == "weight" and metric["unit"] == "kg"
    assert metric["count"] == summary["record_count"] == 3
    assert metric["avg"] == summary["metrics"][0]["avg"] == 71.0
    assert (metric["min"], metric["max"]) == (70.0, 72.0)

    chart = metric["chart"]
    assert all(set(point) == CHART_POINT_KEYS for point in chart)
    assert sum(point["count"] for point in chart) == 3
    assert {point["date"] for point in chart} == {
        "2026-09-27",
        "2026-09-29",
        "2026-10-01",
    }


def test_report_lists_the_sources_that_actually_produced_records(client, db):
    """Records created through the API carry a source; the report echoes them."""
    _, headers = _register(client, "sourcesreport@example.com")
    created = client.post(
        "/api/v1/health/records",
        json={
            "metric_type": "weight",
            "value_num": 70.0,
            "unit": "kg",
            "measured_at": datetime.now(UTC).isoformat(),
        },
        headers=headers,
    )
    assert created.status_code == 201, created.text

    report = _request(
        client,
        headers,
        "custom_range",
        params={
            "start": (utc_today() - timedelta(days=1)).isoformat(),
            "end": utc_today().isoformat(),
        },
    ).json()
    full = client.get(f"{REPORTS_URL}/{report['id']}", headers=headers).json()["payload"]
    assert full["sources"] == ["manual"]


def test_readiness_snapshot_is_embedded_when_history_exists(client, db):
    _, headers = _register(client, "readyreport@example.com")
    _store(
        db,
        "readyreport@example.com",
        [
            {
                "metric_type": "weight",
                "value_num": 70.0,
                "unit": "kg",
                "measured_at": _at("2026-09-27"),
            },
            {
                "metric_type": "weight",
                "value_num": 71.0,
                "unit": "kg",
                "measured_at": _at("2026-09-29"),
            },
        ],
    )
    created = _request(
        client, headers, "custom_range", params={"start": "2026-09-26", "end": "2026-10-02"}
    ).json()
    report = client.get(f"{REPORTS_URL}/{created['id']}", headers=headers).json()["payload"]
    readiness = report["readiness"]
    assert isinstance(readiness, dict)  # records exist: snapshot is embedded
    assert "score" in readiness and "insufficient_data" in readiness
    assert set(readiness["algorithm"]) == {"name", "version"}


def test_doctor_summary_carries_the_profile_sliver(client):
    _, headers = _register(client, "doctor@example.com", display_name="Sara")
    patched = client.patch(
        "/api/v1/profile",
        json={
            "age": 34,
            "gender": "female",
            "height": 168.0,
            "height_unit": "cm",
            "weight": 62.5,
            "weight_unit": "kg",
        },
        headers=headers,
    )
    assert patched.status_code == 200, patched.text

    created = _request(client, headers, "doctor_summary").json()
    report = client.get(f"{REPORTS_URL}/{created['id']}", headers=headers).json()["payload"]
    assert set(report) == PAYLOAD_KEYS | {"profile"}
    assert report["profile"] == {
        "display_name": "Sara",
        "age": 34,
        "gender": "female",
        "height_cm": 168.0,
        "weight_kg": 62.5,
    }


def test_metric_list_is_bounded_and_the_truncation_is_stated(client, db):
    """13 metrics hit the 12-metric bound: keep 12 and say the list is cut."""
    rows = [
        {
            "metric_type": f"metric_{index:02d}",
            "value_num": 1.0,
            "unit": "kg",
            "measured_at": _at("2026-10-01"),
        }
        for index in range(13)
    ]
    _, headers = _register(client, "truncated@example.com")
    _store(db, "truncated@example.com", rows)
    created = _request(
        client,
        headers,
        "custom_range",
        params={"start": "2026-10-01", "end": "2026-10-01"},
    ).json()
    report = client.get(f"{REPORTS_URL}/{created['id']}", headers=headers).json()["payload"]
    assert report["record_count"] == 13
    assert len(report["metrics"]) == 12  # MAX_REPORT_METRICS, not silent
    assert any("truncated" in item for item in report["limitations"])


def test_default_weekly_window_is_seven_inclusive_days(client):
    _, headers = _register(client, "window@example.com")
    report = _request(client, headers, "weekly_summary").json()
    full = client.get(f"{REPORTS_URL}/{report['id']}", headers=headers).json()["payload"]
    today = datetime.now(UTC).date()
    assert full["period"] == {
        "start": (today - timedelta(days=6)).isoformat(),
        "end": today.isoformat(),
    }


# --- Window and key validation ----------------------------------------------


def test_unknown_report_key_is_422(client):
    _, headers = _register(client, "badkey@example.com")
    response = _request(client, headers, "readiness_report")
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"


def test_malformed_report_key_is_422(client):
    _, headers = _register(client, "malformed@example.com")
    assert _request(client, headers, "Weekly Summary").status_code == 422


def test_partial_window_is_422(client):
    _, headers = _register(client, "partial@example.com")
    response = _request(client, headers, "custom_range", params={"start": "2026-10-01"})
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"


def test_reversed_window_is_422(client):
    _, headers = _register(client, "reversed@example.com")
    response = _request(
        client,
        headers,
        "custom_range",
        params={"start": "2026-10-02", "end": "2026-10-01"},
    )
    assert response.status_code == 422


def test_over_long_window_is_422(client):
    _, headers = _register(client, "overlong@example.com")
    response = _request(
        client,
        headers,
        "custom_range",
        params={"start": "2026-01-01", "end": "2026-05-01"},  # 121 days > 90
    )
    assert response.status_code == 422


# --- One row per (user, key) -------------------------------------------------


def test_rerequest_regenerates_the_single_stored_row(client, db):
    _, headers = _register(client, "regen@example.com")
    first = _request(client, headers, "weekly_summary", title="First").json()
    second = _request(client, headers, "weekly_summary", title="Second").json()
    assert first["id"] == second["id"]
    assert second["title"] == "Second"
    assert second["updated_at"] >= first["created_at"]

    listing = client.get(REPORTS_URL, headers=headers).json()
    assert listing["page"]["total"] == 1
    assert len(listing["items"]) == 1


def test_repeated_generation_is_deterministic(client, db):
    """Same data + same algorithm version => byte-identical payload."""
    _, headers = _register(client, "deterministic@example.com")
    _store(
        db,
        "deterministic@example.com",
        [
            {
                "metric_type": "weight",
                "value_num": 70.0,
                "unit": "kg",
                "measured_at": _at("2026-09-27"),
            },
            {
                "metric_type": "weight",
                "value_num": 71.0,
                "unit": "kg",
                "measured_at": _at("2026-09-29"),
            },
        ],
    )
    body = {"key": "custom_range", "params": {"start": "2026-09-26", "end": "2026-10-02"}}

    first_id = client.post(REPORTS_URL, json=body, headers=headers).json()["id"]
    first = client.get(f"{REPORTS_URL}/{first_id}", headers=headers).json()["payload"]
    client.post(REPORTS_URL, json=body, headers=headers)
    second = client.get(f"{REPORTS_URL}/{first_id}", headers=headers).json()["payload"]
    assert first == second


# --- Listing -----------------------------------------------------------------


def test_list_returns_metadata_only(client):
    _, headers = _register(client, "listrep@example.com")
    _request(client, headers, "weekly_summary")
    _request(client, headers, "monthly_summary")
    response = client.get(REPORTS_URL, headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert payload["page"] == {"limit": 50, "offset": 0, "has_more": False, "total": 2}
    assert all(set(item) == METADATA_KEYS for item in payload["items"])  # no bodies
    # Newest first (the list screen's refresh order).
    assert [item["key"] for item in payload["items"]] == ["monthly_summary", "weekly_summary"]

    page = client.get(REPORTS_URL, params={"limit": 1}, headers=headers).json()
    assert page["page"]["has_more"] is True and len(page["items"]) == 1


def test_list_pagination_bounds_are_validated(client):
    _, headers = _register(client, "repbounds@example.com")
    assert client.get(REPORTS_URL, params={"limit": 0}, headers=headers).status_code == 422
    assert client.get(REPORTS_URL, params={"offset": -1}, headers=headers).status_code == 422


# --- Isolation ---------------------------------------------------------------


def test_reports_are_isolated_between_users(client):
    _, victim_headers = _register(client, "repvictim@example.com")
    _, attacker_headers = _register(client, "repattacker@example.com")
    created = _request(client, victim_headers, "weekly_summary").json()

    assert client.get(f"{REPORTS_URL}/{created['id']}", headers=attacker_headers).status_code == 404
    listing = client.get(REPORTS_URL, headers=attacker_headers).json()
    assert listing["items"] == [] and listing["page"]["total"] == 0


def test_get_unknown_report_is_404(client):
    _, headers = _register(client, "repmissing@example.com")
    response = client.get(f"{REPORTS_URL}/999999", headers=headers)
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "not_found"


def _request(client, headers, key, **fields):
    return client.post(REPORTS_URL, json={"key": key, **fields}, headers=headers)


# --- Authentication boundary -------------------------------------------------


def test_report_routes_require_a_token(client):
    assert client.post(REPORTS_URL, json={"key": "weekly_summary"}).status_code == 401
    assert client.get(REPORTS_URL).status_code == 401
    assert client.get(f"{REPORTS_URL}/1").status_code == 401


def test_forged_token_is_rejected(client):
    headers = {"Authorization": "Bearer not.a.token"}
    assert client.get(REPORTS_URL, headers=headers).status_code == 401
    assert _request(client, headers, "weekly_summary").status_code == 401


def test_token_for_a_deleted_account_is_unauthorized(client):
    headers = {"Authorization": f"Bearer {create_access_token(999_999, 1)}"}
    assert client.get(REPORTS_URL, headers=headers).status_code == 401
    assert _request(client, headers, "weekly_summary").status_code == 401
