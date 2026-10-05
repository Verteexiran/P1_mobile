"""Task A6: source-agnostic health-data API through API/integration tests.

Covers the whole success condition — creation, retrieval, date/metric/source/
device filtering, pagination, deterministic source-aware duplicate handling,
technical validation (malformed rejected, unusual-but-valid accepted), and the
authorization boundary. Identity always comes from the access token, so the
cross-user tests prove the token — never the body — selects the records
(ADR-0002). No test touches Android/iOS logic: every origin reduces to
source_key/source_record_id/device_id.
"""

from sqlalchemy import select

from app.core.security import create_access_token
from app.models.health import HealthProvenance, HealthRecord

RECORDS_URL = "/api/v1/health/records"
PASSWORD = "correct-horse"
STAMP = "2026-10-03T10:30:00Z"


def _register(client, email, password=PASSWORD):
    """Signup + verify a fresh account; return tokens and auth headers."""
    from app.services.otp_providers import get_otp_provider

    assert client.post("/api/v1/auth/signup", json={"email": email, "password": password})
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return tokens, {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _post(client, headers, **fields):
    body = {"metric_type": "heart_rate", "measured_at": STAMP, "value_num": 72.0, "unit": "bpm"}
    body.update(fields)
    return client.post(RECORDS_URL, json=body, headers=headers)


# --- Authentication boundary -------------------------------------------------


def test_create_requires_a_token(client):
    response = client.post(RECORDS_URL, json={"metric_type": "heart_rate"})
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"


def test_reads_require_a_token(client):
    assert client.get(RECORDS_URL).status_code == 401
    assert client.get(f"{RECORDS_URL}/1").status_code == 401


def test_forged_token_is_rejected(client):
    headers = {"Authorization": "Bearer not.a.token"}
    assert client.post(RECORDS_URL, json={}, headers=headers).status_code == 401
    assert client.get(RECORDS_URL, headers=headers).status_code == 401


def test_token_for_a_deleted_account_is_unauthorized(client):
    token = create_access_token(999_999, 1)
    headers = {"Authorization": f"Bearer {token}"}
    response = client.get(RECORDS_URL, headers=headers)
    assert response.status_code == 401
    # create path hits the auth context first (no user lookup needed to refuse)
    assert client.post(RECORDS_URL, json={}, headers=headers).status_code in (401, 422)


# --- Creation and retrieval --------------------------------------------------


def test_create_returns_the_canonical_shape(client, db):
    tokens, headers = _register(client, "create@example.com")
    response = _post(client, headers, source_key="manual", source_record_id="hr-1")
    assert response.status_code == 201, response.text
    payload = response.json()
    assert payload["user_id"] == tokens["user"]["id"]
    assert payload["metric_type"] == "heart_rate"
    assert payload["value_num"] == 72.0 and payload["unit"] == "bpm"
    assert payload["measured_at"].startswith("2026-10-03T10:30:00")
    assert payload["source_id"] is not None and payload["id"] > 0
    assert payload["created_at"] and payload["updated_at"]

    # ... and the row really is in the database, with provenance.
    stored = db.get(HealthRecord, payload["id"])
    assert stored is not None and stored.user_id == tokens["user"]["id"]
    assert stored.measured_at.isoformat().startswith("2026-10-03T10:30:00")
    provenance = db.scalars(
        select(HealthProvenance).where(HealthProvenance.record_id == stored.id)
    ).all()
    assert len(provenance) == 1 and provenance[0].event == "ingested"
    detail = provenance[0].detail
    assert "source=manual" in detail and "source_record_id=hr-1" in detail
    assert provenance[0].created_at is not None  # the ingestion timestamp


def test_create_body_never_carries_identity(client):
    _, headers = _register(client, "noid@example.com")
    response = client.post(
        RECORDS_URL,
        json={"user_id": 1, "metric_type": "heart_rate", "measured_at": STAMP, "value_num": 1.0},
        headers=headers,
    )
    assert response.status_code == 422


def test_get_one_record_returns_the_stored_row(client):
    _, headers = _register(client, "getone@example.com")
    created = _post(client, headers).json()
    response = client.get(f"{RECORDS_URL}/{created['id']}", headers=headers)
    assert response.status_code == 200
    assert response.json() == created


def test_get_unknown_record_is_404(client):
    _, headers = _register(client, "missing@example.com")
    response = client.get(f"{RECORDS_URL}/999999", headers=headers)
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "not_found"


def test_users_cannot_read_each_others_records(client):
    _, victim_headers = _register(client, "recordvictim@example.com")
    _, attacker_headers = _register(client, "recordattacker@example.com")
    created = _post(client, victim_headers).json()

    assert client.get(f"{RECORDS_URL}/{created['id']}", headers=attacker_headers).status_code == 404
    assert client.get(RECORDS_URL, headers=attacker_headers).json()["items"] == []
    assert client.get(RECORDS_URL, headers=victim_headers).json()["page"]["total"] == 1


def test_records_default_to_the_manual_source(client):
    _, headers = _register(client, "defaultsrc@example.com")
    payload = _post(client, headers).json()
    assert payload["source_id"] is not None
    filtered = client.get(RECORDS_URL, params={"source_key": "manual"}, headers=headers).json()
    assert filtered["page"]["total"] == 1


def test_composite_and_text_values_are_stored(client):
    _, headers = _register(client, "composite@example.com")
    pressure = _post(
        client,
        headers,
        metric_type="blood_pressure",
        value_num=120.0,
        value_num_secondary=80.0,
        unit="mmHg",
    )
    assert pressure.status_code == 201
    assert (pressure.json()["value_num"], pressure.json()["value_num_secondary"]) == (120.0, 80.0)
    note = _post(
        client,
        headers,
        metric_type="symptom",
        value_num=None,
        value_text=" headache ",
        unit=None,
    )
    assert note.status_code == 201, note.text
    assert note.json()["value_text"] == "headache"  # trimmed, not blank
    assert note.json()["value_num"] is None


# --- Filtering ----------------------------------------------------------------


def _seed_filters(client, db, user_id, headers):
    """Two metrics across three sources and four days; returns device id.

    The test database is built by ``create_all`` (not migrations), so the A6
    seed rows may not exist here — create the device through the API surface
    of the ORM directly via get-or-create on the source vocabulary.
    """
    from app.models.health import Device
    from app.repositories.health_source_repository import KNOWN_SOURCES, HealthSourceRepository

    db.expire_all()
    sources = HealthSourceRepository(db)
    for key, display in KNOWN_SOURCES:
        sources.get_or_create(key, display)
    db.commit()
    manual = sources.get_by_key("manual")
    assert manual is not None
    watch = Device(user_id=user_id, source_id=manual.id, name="Watch", external_id="watch-1")
    db.add(watch)
    db.commit()
    watch_id = watch.id
    days = ["2026-09-30T08:00:00Z", "2026-10-01T08:00:00Z", "2026-10-02T08:00:00Z"]
    for day in days:
        assert _post(client, headers, measured_at=day, source_key="manual").status_code == 201
    assert (
        _post(
            client,
            headers,
            measured_at="2026-10-01T09:00:00Z",
            metric_type="weight",
            value_num=70.5,
            unit="kg",
            source_key="apple_health",
            source_record_id="hk-1",
        ).status_code
        == 201
    )
    assert (
        _post(
            client,
            headers,
            measured_at="2026-10-02T09:00:00Z",
            metric_type="weight",
            value_num=70.2,
            unit="kg",
            source_key="google_fit",
            source_record_id="hc-1",
            device_id=watch_id,
        ).status_code
        == 201
    )
    return watch_id


def test_filter_by_metric(client, db):
    tokens, headers = _register(client, "bymetric@example.com")
    _seed_filters(client, db, tokens["user"]["id"], headers)
    payload = client.get(RECORDS_URL, params={"metric_type": "weight"}, headers=headers).json()
    assert payload["page"]["total"] == 2
    assert {item["metric_type"] for item in payload["items"]} == {"weight"}


def test_filter_by_date_range_is_inclusive(client, db):
    tokens, headers = _register(client, "bydate@example.com")
    _seed_filters(client, db, tokens["user"]["id"], headers)
    params = {"start": "2026-10-01T00:00:00Z", "end": "2026-10-01T23:59:59Z"}
    payload = client.get(RECORDS_URL, params=params, headers=headers).json()
    assert payload["page"]["total"] == 2  # one heart_rate + one weight on Oct 1
    assert {item["measured_at"][:10] for item in payload["items"]} == {"2026-10-01"}

    single = client.get(
        RECORDS_URL,
        params={"start": "2026-10-01T08:00:00Z", "end": "2026-10-01T08:00:00Z"},
        headers=headers,
    ).json()
    assert single["page"]["total"] == 1  # bounds are inclusive


def test_start_after_end_is_rejected(client):
    _, headers = _register(client, "badrange@example.com")
    response = client.get(
        RECORDS_URL,
        params={"start": "2026-10-02T00:00:00Z", "end": "2026-10-01T00:00:00Z"},
        headers=headers,
    )
    assert response.status_code == 422


def test_filter_by_source(client, db):
    tokens, headers = _register(client, "bysource@example.com")
    _seed_filters(client, db, tokens["user"]["id"], headers)
    for source_key, total in (("manual", 3), ("apple_health", 1), ("google_fit", 1)):
        payload = client.get(RECORDS_URL, params={"source_key": source_key}, headers=headers).json()
        assert payload["page"]["total"] == total, source_key


def test_filter_by_device(client, db):
    tokens, headers = _register(client, "bydevice@example.com")
    watch_id = _seed_filters(client, db, tokens["user"]["id"], headers)
    payload = client.get(RECORDS_URL, params={"device_id": watch_id}, headers=headers).json()
    assert payload["page"]["total"] == 1
    assert payload["items"][0]["device_id"] == watch_id


def test_combined_filters_narrow_together(client, db):
    tokens, headers = _register(client, "combined@example.com")
    _seed_filters(client, db, tokens["user"]["id"], headers)
    params = {
        "metric_type": "heart_rate",
        "source_key": "manual",
        "start": "2026-10-01T00:00:00Z",
        "end": "2026-10-02T23:59:59Z",
    }
    payload = client.get(RECORDS_URL, params=params, headers=headers).json()
    assert payload["page"]["total"] == 2


def test_list_is_ordered_by_measured_time_then_id(client, db):
    tokens, headers = _register(client, "ordered@example.com")
    _seed_filters(client, db, tokens["user"]["id"], headers)
    items = client.get(RECORDS_URL, params={"limit": 500}, headers=headers).json()["items"]
    keys = [(item["measured_at"], item["id"]) for item in items]
    assert keys == sorted(keys)
    assert len(items) == 5


# --- Pagination -----------------------------------------------------------------


def test_pages_walk_the_whole_history(client, db):
    tokens, headers = _register(client, "pages@example.com")
    for day in range(1, 8):
        assert _post(client, headers, measured_at=f"2026-10-{day:02d}T08:00:00Z").status_code == 201
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 7

    first = client.get(RECORDS_URL, params={"limit": 3, "offset": 0}, headers=headers).json()
    second = client.get(RECORDS_URL, params={"limit": 3, "offset": 3}, headers=headers).json()
    third = client.get(RECORDS_URL, params={"limit": 3, "offset": 6}, headers=headers).json()
    assert [item["id"] for item in first["items"] + second["items"] + third["items"]] == sorted(
        item["id"] for item in first["items"] + second["items"] + third["items"]
    )
    assert (first["page"]["has_more"], second["page"]["has_more"]) == (True, True)
    assert third["page"]["has_more"] is False
    assert all(page["page"]["total"] == 7 for page in (first, second, third))
    assert all(page["page"]["limit"] == 3 for page in (first, second, third))
    assert [page["page"]["offset"] for page in (first, second, third)] == [0, 3, 6]

    beyond = client.get(RECORDS_URL, params={"limit": 3, "offset": 99}, headers=headers).json()
    assert beyond["items"] == [] and beyond["page"]["has_more"] is False
    assert beyond["page"]["total"] == 7


def test_limit_bounds_are_enforced(client):
    _, headers = _register(client, "bounds@example.com")
    assert client.get(RECORDS_URL, params={"limit": 0}, headers=headers).status_code == 422
    assert client.get(RECORDS_URL, params={"limit": 501}, headers=headers).status_code == 422
    assert client.get(RECORDS_URL, params={"offset": -1}, headers=headers).status_code == 422


def test_filters_page_with_the_same_total(client, db):
    tokens, headers = _register(client, "filterpage@example.com")
    _seed_filters(client, db, tokens["user"]["id"], headers)
    page = client.get(
        RECORDS_URL, params={"metric_type": "weight", "limit": 1, "offset": 1}, headers=headers
    ).json()
    assert page["page"] == {"limit": 1, "offset": 1, "has_more": False, "total": 2}
    assert len(page["items"]) == 1


# --- Duplicates -----------------------------------------------------------------


def test_repost_returns_the_stored_row_with_200(client, db):
    tokens, headers = _register(client, "repost@example.com")
    body = {"source_key": "apple_health", "source_record_id": "hk-9", "value_num": 71.0}
    first = _post(client, headers, **body)
    assert first.status_code == 201
    second = _post(client, headers, **body)
    assert second.status_code == 200  # idempotent, not an error
    assert second.json()["id"] == first.json()["id"]
    count = db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count()
    assert count == 1


def test_equal_values_are_not_duplicates(client, db):
    """Same value, different vendor ids → two rows (values never dedup)."""
    tokens, headers = _register(client, "equalvals@example.com")
    assert _post(client, headers, source_record_id="hk-1").status_code == 201
    assert _post(client, headers, source_record_id="hk-2").status_code == 201
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 2


def test_same_vendor_id_on_another_source_is_not_a_duplicate(client, db):
    tokens, headers = _register(client, "twosources@example.com")
    kwargs = {"source_record_id": "shared-1"}
    assert _post(client, headers, source_key="apple_health", **kwargs).status_code == 201
    assert _post(client, headers, source_key="google_fit", **kwargs).status_code == 201
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 2


def test_same_vendor_id_at_another_time_is_not_a_duplicate(client, db):
    tokens, headers = _register(client, "twotimes@example.com")
    kwargs = {"source_key": "apple_health", "source_record_id": "hk-1"}
    assert _post(client, headers, measured_at="2026-10-01T08:00:00Z", **kwargs).status_code == 201
    assert _post(client, headers, measured_at="2026-10-02T08:00:00Z", **kwargs).status_code == 201
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 2


def test_duplicates_are_scoped_per_user(client, db):
    _, victim_headers = _register(client, "dupvictim@example.com")
    tokens, headers = _register(client, "dupother@example.com")
    body = {"source_key": "apple_health", "source_record_id": "hk-1"}
    assert _post(client, victim_headers, **body).status_code == 201
    assert _post(client, headers, **body).status_code == 201  # other user's key space
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 1


def test_duplicate_repost_does_not_add_provenance(client, db):
    _, headers = _register(client, "dupprov@example.com")
    body = {"source_key": "manual", "source_record_id": "m-1"}
    record_id = _post(client, headers, **body).json()["id"]
    _post(client, headers, **body)
    rows = db.scalars(select(HealthProvenance).where(HealthProvenance.record_id == record_id)).all()
    assert len(rows) == 1


# --- Validation (technical only, never clinical) ----------------------------------


def test_missing_value_is_rejected(client):
    _, headers = _register(client, "noval@example.com")
    body = {"metric_type": "heart_rate", "measured_at": STAMP, "unit": "bpm"}
    response = client.post(RECORDS_URL, json=body, headers=headers)
    assert response.status_code == 422


def test_missing_metric_or_timestamp_is_rejected(client):
    _, headers = _register(client, "nometa@example.com")
    assert _post(client, headers, metric_type=None).status_code == 422
    assert _post(client, headers, measured_at=None).status_code == 422


def test_malformed_values_are_rejected(client):
    _, headers = _register(client, "malformed@example.com")
    assert _post(client, headers, value_num="seventy").status_code == 422
    assert _post(client, headers, value_num=True).status_code == 422
    response = _post(client, headers, value_num=None, value_text="   ")
    assert response.status_code == 422  # blank text is not a value
    assert _post(client, headers, measured_at="not-a-date").status_code == 422
    assert _post(client, headers, device_id="watch").status_code == 422


def test_non_finite_numbers_are_rejected_at_the_service_boundary(db):
    """NaN/inf never reach JSON: the validator refuses them before storage."""
    from pydantic import ValidationError

    from app.schemas.health_record import HealthRecordCreateRequest

    for bad in (float("nan"), float("inf"), float("-inf")):
        try:
            HealthRecordCreateRequest.model_validate(
                {"metric_type": "heart_rate", "measured_at": STAMP, "value_num": bad}
            )
        except ValidationError:
            continue
        raise AssertionError(f"non-finite value accepted: {bad}")
    assert db is not None  # fixture keeps the session contract explicit


def test_unknown_device_is_rejected(client, db):
    tokens, headers = _register(client, "baddevice@example.com")
    assert _post(client, headers, device_id=999999).status_code == 422
    # ... and another user's device is equally unknown to the caller.
    other_tokens, _other_headers = _register(client, "deviceowner@example.com")
    from app.models.health import Device
    from app.repositories.health_source_repository import KNOWN_SOURCES, HealthSourceRepository

    sources = HealthSourceRepository(db)
    for key, display in KNOWN_SOURCES:
        sources.get_or_create(key, display)
    db.commit()
    manual = sources.get_by_key("manual")
    foreign = Device(user_id=other_tokens["user"]["id"], source_id=manual.id, name="Theirs")
    db.add(foreign)
    db.commit()
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 0
    assert _post(client, headers, device_id=foreign.id).status_code == 422
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 0


def test_rejected_create_stores_nothing(client, db):
    tokens, headers = _register(client, "nostore@example.com")
    assert _post(client, headers, value_num=None).status_code == 422
    assert db.query(HealthRecord).filter_by(user_id=tokens["user"]["id"]).count() == 0


def test_medically_unusual_but_valid_values_are_accepted(client):
    """No clinical judgement: startling readings are stored as-is."""
    _, headers = _register(client, "unusual@example.com")
    bodies = (
        {"metric_type": "heart_rate", "measured_at": "2026-10-01T08:00:00Z", "value_num": 220.0},
        {"metric_type": "heart_rate", "measured_at": "2026-10-02T08:00:00Z", "value_num": 30.0},
        {
            "metric_type": "blood_pressure",
            "measured_at": "2026-10-03T08:00:00Z",
            "value_num": 250.0,
            "value_num_secondary": 150.0,
        },
    )
    for body in bodies:
        response = client.post(RECORDS_URL, json=body, headers=headers)
        assert response.status_code == 201, body


def test_vendor_extras_survive_the_round_trip(client):
    _, headers = _register(client, "extra@example.com")
    extra = {"health_connect": {"package": "com.example", "raw": [1, 2]}}
    payload = _post(client, headers, extra=extra).json()
    assert payload["extra"] == extra
    fetched = client.get(f"{RECORDS_URL}/{payload['id']}", headers=headers).json()
    assert fetched["extra"] == extra


def test_provenance_preserves_source_device_and_times(client, db):
    tokens, headers = _register(client, "prov@example.com")
    from app.models.health import Device
    from app.repositories.health_source_repository import KNOWN_SOURCES, HealthSourceRepository

    sources = HealthSourceRepository(db)
    for key, display in KNOWN_SOURCES:
        sources.get_or_create(key, display)
    db.commit()
    manual = sources.get_by_key("manual")
    device = Device(user_id=tokens["user"]["id"], source_id=manual.id, name="Phone")
    db.add(device)
    db.commit()
    payload = _post(
        client,
        headers,
        measured_at="2026-10-02T07:30:00Z",
        device_id=device.id,
        source_record_id="m-42",
    ).json()
    stored = db.get(HealthRecord, payload["id"])
    assert (stored.source_id, stored.device_id) == (manual.id, device.id)
    assert stored.source_record_id == "m-42"  # the vendor id, verbatim
    assert stored.measured_at.isoformat().startswith("2026-10-02T07:30:00")
    provenance = db.scalars(
        select(HealthProvenance).where(HealthProvenance.record_id == stored.id)
    ).one()
    assert f"device={device.id}" in provenance.detail
    assert stored.created_at is not None  # ingestion timestamp, server-side
