"""Task A7: synchronization service over the frozen A3 sync contract.

Covers the whole success condition — first sync, repeated sync, duplicate
request (batch replay), partial batch failure, malformed records, unauthorized
sync, retry, and interruption recovery. Identity always comes from the access
token: no payload field selects an owner, every cursor, batch, and record is
scoped to its user (ADR-0002), and the local-first boundary holds: upload is
explicit and bounded, download is incremental behind opaque cursors (ADR-0003,
ADR-0005).
"""

import json
from unittest.mock import patch

import pytest
from sqlalchemy import func, select
from sqlalchemy.exc import OperationalError

from app.core.security import create_access_token
from app.models.health import Device, HealthRecord, SyncBatch, SyncState
from app.services.health_record_service import HealthRecordService

STATUS_URL = "/api/v1/sync/status"
UPLOAD_URL = "/api/v1/sync/upload"
CHANGES_URL = "/api/v1/sync/changes"
STAMP = "2026-10-03T10:30:00Z"


def _register(client, email):
    """Signup + verify a fresh account; return tokens and auth headers."""
    from app.services.otp_providers import get_otp_provider

    assert client.post("/api/v1/auth/signup", json={"email": email, "password": "correct-horse"})
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return tokens, {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _record(client_record_id, *, value=72.0, stamp=STAMP, metric="heart_rate", unit="bpm"):
    """One contract-shaped batch record."""
    return {
        "client_record_id": client_record_id,
        "metric_type": metric,
        "measured_at": stamp,
        "value_num": value,
        "unit": unit,
    }


def _many(*client_record_ids):
    """Distinct-timestamp records (the dedup tuple ignores values)."""
    return [
        _record(name, stamp=f"2026-10-03T10:{30 + index:02d}:00Z")
        for index, name in enumerate(client_record_ids)
    ]


def _batch(client_id, records, *, source_key="manual", device_id=None, **extra):
    body = {"source_key": source_key, "client_id": client_id, "records": records}
    if device_id is not None:
        body["device_id"] = device_id
    body.update(extra)
    return body


def _upload(client, headers, body):
    return client.post(UPLOAD_URL, json=body, headers=headers)


def _upload_raw(client, headers, body):
    """POST a batch whose floats may be NaN (the stdlib allows it, httpx does not)."""
    return client.post(
        UPLOAD_URL,
        content=json.dumps(body),
        headers={**headers, "Content-Type": "application/json"},
    )


def _count(db, model):
    return db.scalar(select(func.count()).select_from(model))


# --- Authentication boundary -------------------------------------------------


def test_sync_endpoints_require_a_token(client):
    assert client.get(STATUS_URL).status_code == 401
    assert client.post(UPLOAD_URL, json={}).status_code == 401
    assert client.get(CHANGES_URL).status_code == 401


def test_forged_token_is_rejected(client):
    headers = {"Authorization": "Bearer not.a.token"}
    assert client.get(STATUS_URL, headers=headers).status_code == 401
    assert client.post(UPLOAD_URL, json={}, headers=headers).status_code == 401
    assert client.get(CHANGES_URL, headers=headers).status_code == 401


def test_token_for_a_deleted_account_is_unauthorized(client):
    headers = {"Authorization": f"Bearer {create_access_token(999_999, 1)}"}
    assert client.get(STATUS_URL, headers=headers).status_code == 401
    dead = _batch("b", [_record("r")])
    assert client.post(UPLOAD_URL, json=dead, headers=headers).status_code == 401
    assert client.get(CHANGES_URL, headers=headers).status_code == 401


# --- GET /sync/status --------------------------------------------------------


def test_first_status_is_empty_with_limits(client):
    _, headers = _register(client, "status-empty@example.com")
    response = client.get(STATUS_URL, headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert set(payload) == {"server_time", "max_batch_size", "sources"}
    assert payload["max_batch_size"] == 500
    assert payload["sources"] == []
    assert payload["server_time"]


def test_status_reports_upload_watermark_after_first_sync(client):
    _, headers = _register(client, "status-watermark@example.com")
    upload = _upload(client, headers, _batch("batch-1", [_record("row-1")]))
    assert upload.status_code == 200, upload.text
    sources = client.get(STATUS_URL, headers=headers).json()["sources"]
    assert len(sources) == 1
    entry = sources[0]
    assert entry["source_key"] == "manual"
    assert entry["cursor"] == upload.json()["next_cursor"]
    assert entry["last_sync_at"] is not None


# --- First sync --------------------------------------------------------------


def test_first_sync_stores_records_batches_and_metadata(client, db):
    _, headers = _register(client, "first-sync@example.com")
    response = _upload(client, headers, _batch("batch-first", _many("row-0", "row-1", "row-2")))
    assert response.status_code == 200, response.text
    payload = response.json()
    assert set(payload) == {
        "client_id",
        "accepted",
        "duplicates",
        "rejected",
        "failed",
        "next_cursor",
        "server_time",
    }
    assert payload["client_id"] == "batch-first"
    assert payload["accepted"] == 3
    assert payload["duplicates"] == 0
    assert payload["rejected"] == [] and payload["failed"] == []
    assert payload["next_cursor"]

    rows = db.scalars(select(HealthRecord)).all()
    assert len(rows) == 3
    assert {row.client_record_id for row in rows} == {"row-0", "row-1", "row-2"}
    assert all(row.source_id is not None and row.user_id is not None for row in rows)
    assert _count(db, SyncBatch) == 1
    assert _count(db, SyncState) == 1


def test_upload_body_identity_field_never_changes_ownership(client, db):
    tokens, headers = _register(client, "no-client-identity@example.com")
    body = _batch("batch-noid", [_record("row-1")], user_id=tokens["user"]["id"] + 1)
    response = _upload(client, headers, body)
    assert response.status_code == 200, response.text  # extra keys are ignored...
    row = db.scalars(select(HealthRecord)).one()
    assert row.user_id == tokens["user"]["id"]  # ...and never select an owner


# --- Idempotency: duplicate request, repeated sync, retries -------------------


def test_duplicate_batch_request_replays_the_stored_result(client, db):
    _, headers = _register(client, "dup-request@example.com")
    body = _batch("batch-dup", _many("row-0", "row-1"))
    first = _upload(client, headers, body)
    assert first.status_code == 200, first.text
    assert first.json()["accepted"] == 2

    second = _upload(client, headers, body)  # identical retry of the same batch
    assert second.status_code == 200, second.text
    for key in ("client_id", "accepted", "duplicates", "rejected", "failed", "next_cursor"):
        assert second.json()[key] == first.json()[key], key
    assert second.json()["server_time"]  # fresh timestamp on replay
    assert _count(db, HealthRecord) == 2  # never doubled
    assert _count(db, SyncBatch) == 1  # one stored result


def test_repeated_sync_counts_tuple_duplicates(client, db):
    _, headers = _register(client, "repeat-sync@example.com")
    records = _many("row-0", "row-1")
    _upload(client, headers, _batch("batch-a", records))
    # A later sync re-sends the same measurements under NEW client ids: only
    # the A6 dedup tuple (metric, time, source, vendor id) can catch this.
    renamed = [
        {**records[0], "client_record_id": "renamed-0"},
        {**records[1], "client_record_id": "renamed-1"},
    ]
    second = _upload(client, headers, _batch("batch-b", renamed))
    payload = second.json()
    assert payload["accepted"] == 0
    assert payload["duplicates"] == 2
    assert payload["rejected"] == [] and payload["failed"] == []
    assert _count(db, HealthRecord) == 2
    assert _count(db, SyncBatch) == 2


def test_repeated_client_record_ids_are_duplicates_not_new_rows(client, db):
    _, headers = _register(client, "repeat-ids@example.com")
    records = _many("row-0", "row-1")
    _upload(client, headers, _batch("batch-a", records))
    second = _upload(client, headers, _batch("batch-b", records))  # new client_id, same rows
    payload = second.json()
    assert payload["accepted"] == 0
    assert payload["duplicates"] == 2
    assert payload["rejected"] == []
    assert _count(db, HealthRecord) == 2


def test_client_record_id_reused_with_different_data_is_rejected(client, db):
    _, headers = _register(client, "conflict@example.com")
    _upload(client, headers, _batch("batch-a", [_record("row-1", value=72.0)]))
    conflict = [_record("row-1", value=180.0)]  # same id, different measurement
    second = _upload(client, headers, _batch("batch-b", conflict))
    payload = second.json()
    assert payload["accepted"] == 0 and payload["duplicates"] == 0
    assert payload["failed"] == []
    assert payload["rejected"][0]["code"] == "duplicate"
    assert payload["rejected"][0]["client_record_id"] == "row-1"
    row = db.scalars(select(HealthRecord)).one()
    assert row.value_num == 72.0  # the conflicting value was never stored
    assert _count(db, HealthRecord) == 1


# --- Partial failure and malformed records -----------------------------------


def test_partial_batch_failure_reports_every_outcome(client, db):
    _, headers = _register(client, "partial@example.com")
    records = [
        _record("good", value=71.0),
        _record("blank-metric", metric="   "),
        {"client_record_id": "no-values", "metric_type": "heart_rate", "measured_at": STAMP},
        _record("nan", value=float("nan")),
    ]
    response = _upload_raw(client, headers, _batch("batch-partial", records))
    assert response.status_code == 200, response.text
    payload = response.json()
    assert payload["accepted"] == 1
    assert payload["duplicates"] == 0
    assert payload["failed"] == []
    codes = {item["client_record_id"]: item["code"] for item in payload["rejected"]}
    assert codes == {
        "blank-metric": "invalid_metric",
        "no-values": "invalid_value",
        "nan": "invalid_value",
    }
    assert payload["next_cursor"]  # something was stored
    stored = db.scalars(select(HealthRecord)).all()
    assert [row.client_record_id for row in stored] == ["good"]
    assert _count(db, SyncBatch) == 1  # the outcome stays replayable


def test_missing_required_field_is_422_with_field_details(client):
    _, headers = _register(client, "malformed@example.com")
    record = {"client_record_id": "row-1", "metric_type": "heart_rate", "value_num": 72.0}
    response = _upload(client, headers, _batch("batch-bad", [record]))  # no measured_at
    assert response.status_code == 422
    error = response.json()["error"]
    assert error["code"] == "validation_error"
    assert any(detail["field"] == "records.0.measured_at" for detail in error["details"])


def test_empty_and_oversized_batches_are_422(client):
    _, headers = _register(client, "bounds@example.com")
    assert _upload(client, headers, _batch("batch-empty", [])).status_code == 422
    oversized = _many(*(f"row-{i}" for i in range(501)))
    assert _upload(client, headers, _batch("batch-big", oversized)).status_code == 422


def test_boolean_value_is_rejected_at_the_schema_level(client):
    _, headers = _register(client, "boolean@example.com")
    records = [{**_record("row-1"), "value_num": True}]
    response = _upload(client, headers, _batch("batch-bool", records))
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"


def test_unknown_source_rejects_every_record(client, db):
    _, headers = _register(client, "unknown-source@example.com")
    response = _upload(
        client, headers, _batch("batch-unknown", _many("row-0", "row-1"), source_key="fitbit")
    )
    assert response.status_code == 200, response.text
    payload = response.json()
    assert payload["accepted"] == 0 and payload["duplicates"] == 0
    assert {item["code"] for item in payload["rejected"]} == {"unknown_source"}
    assert payload["next_cursor"] is None
    assert _count(db, HealthRecord) == 0
    assert _count(db, SyncState) == 0  # nothing synced → no watermark
    batch = db.scalar(select(SyncBatch))  # rejected outcome still stored, not lost
    assert batch is not None and batch.record_count == 2
    assert len(batch.rejected) == 2


# --- Retry, server-side failure, interruption recovery -----------------------


def test_retry_after_a_failed_request_succeeds_with_the_same_client_id(client, db):
    tokens, headers = _register(client, "retry@example.com")
    other, _ = _register(client, "retry-other@example.com")
    foreign = Device(user_id=other["user"]["id"], name="foreign watch")
    db.add(foreign)
    db.commit()

    body = _batch("batch-retry", [_record("row-1")], device_id=foreign.id)
    rejected = _upload(client, headers, body)
    assert rejected.status_code == 422  # cross-user device → nothing written
    assert _count(db, HealthRecord) == 0
    assert _count(db, SyncBatch) == 0  # no replay tombstone: the batch may be retried

    own = Device(user_id=tokens["user"]["id"], name="my watch")
    db.add(own)
    db.commit()
    body["device_id"] = own.id
    retried = _upload(client, headers, body)  # same client_id, corrected request
    assert retried.status_code == 200, retried.text
    assert retried.json()["accepted"] == 1
    row = db.scalars(select(HealthRecord)).one()
    assert row.device_id == own.id and row.user_id == tokens["user"]["id"]
    # an unknown device id is rejected too (validated before any write)
    unknown = _batch("batch-unknown-device", [_record("row-2")], device_id=999_999)
    assert _upload(client, headers, unknown).status_code == 422


def test_server_side_failure_counts_as_failed_and_stays_retryable(client, db):
    _, headers = _register(client, "storage-fail@example.com")
    records = _many("row-1", "row-2", "row-3")
    original = HealthRecordService.create_record

    def _break_one(self, **kwargs):
        if kwargs.get("client_record_id") == "row-2":
            raise OperationalError("INSERT INTO health_records", {}, Exception("disk I/O error"))
        return original(self, **kwargs)

    with patch.object(HealthRecordService, "create_record", _break_one):
        response = _upload(client, headers, _batch("batch-fail", records))
    assert response.status_code == 200, response.text
    payload = response.json()
    assert payload["accepted"] == 2  # the rest of the batch still landed
    assert payload["duplicates"] == 0
    assert payload["rejected"] == []
    assert len(payload["failed"]) == 1
    assert payload["failed"][0]["client_record_id"] == "row-2"
    assert payload["failed"][0]["code"] == "storage_error"
    assert payload["failed"][0]["retryable"] is True

    # the failed record is preserved in the stored batch result...
    replay = _upload(client, headers, _batch("batch-fail", records)).json()
    assert replay["failed"][0]["client_record_id"] == "row-2"
    # ...and a follow-up batch (new client_id) completes the sync
    followup = _upload(client, headers, _batch("batch-fail-2", records)).json()
    assert followup["accepted"] == 1  # row-2 stored now
    assert followup["duplicates"] == 2  # row-1 and row-3 already there
    assert followup["failed"] == [] and followup["rejected"] == []
    assert _count(db, HealthRecord) == 3


def test_interrupted_upload_recovers_on_retry(client, db):
    _, headers = _register(client, "interrupt@example.com")
    records = _many("row-0", "row-1", "row-2")
    body = _batch("batch-crash", records)
    original = HealthRecordService.create_record
    calls = {"count": 0}

    def _crash_mid_batch(self, **kwargs):
        calls["count"] += 1
        if calls["count"] == 3:
            raise RuntimeError("simulated interruption")
        return original(self, **kwargs)

    with (
        patch.object(HealthRecordService, "create_record", _crash_mid_batch),
        # The error handler sends the 500 envelope, then the exception
        # surfaces: from the client's side the response never arrived —
        # exactly the interruption this scenario reproduces.
        pytest.raises(RuntimeError, match="simulated interruption"),
    ):
        _upload(client, headers, body)
    # durable prefix: two records stored, no batch metadata, no watermark
    assert _count(db, HealthRecord) == 2
    assert _count(db, SyncBatch) == 0
    assert _count(db, SyncState) == 0

    retried = _upload(client, headers, body)  # same batch after the crash
    assert retried.status_code == 200, retried.text
    payload = retried.json()
    assert payload["accepted"] == 1  # only the missing record was added
    assert payload["duplicates"] == 2  # the stored prefix deduplicated
    assert payload["rejected"] == [] and payload["failed"] == []
    assert payload["next_cursor"] is not None
    assert _count(db, HealthRecord) == 3
    assert _count(db, SyncBatch) == 1

    replay = _upload(client, headers, body).json()  # converged for good
    assert (replay["accepted"], replay["duplicates"]) == (1, 2)
    assert _count(db, HealthRecord) == 3


# --- Authorization boundary ---------------------------------------------------


def test_cross_user_sync_is_fully_isolated(client, db):
    alice_tokens, alice = _register(client, "alice@example.com")
    bob_tokens, bob = _register(client, "bob@example.com")
    alice_id = alice_tokens["user"]["id"]
    bob_id = bob_tokens["user"]["id"]

    upload = _upload(client, alice, _batch("batch-alice", _many("a-0", "a-1")))
    assert upload.status_code == 200 and upload.json()["accepted"] == 2

    # status: each account only ever sees its own watermarks
    assert len(client.get(STATUS_URL, headers=alice).json()["sources"]) == 1
    assert client.get(STATUS_URL, headers=bob).json()["sources"] == []

    # changes: bob's first pull never contains alice's records
    bob_changes = client.get(CHANGES_URL, headers=bob).json()
    assert bob_changes["changes"] == []
    alice_changes = client.get(CHANGES_URL, headers=alice).json()["changes"]
    assert len(alice_changes) == 2
    assert {change["record"]["user_id"] for change in alice_changes} == {alice_id}

    # bob cannot attach an upload to alice's device (no cross-user writes)
    device = Device(user_id=alice_id, name="alice watch")
    db.add(device)
    db.commit()
    foreign = _upload(client, bob, _batch("batch-bob", [_record("b-1")], device_id=device.id))
    assert foreign.status_code == 422
    assert _count(db, HealthRecord) == 2  # untouched

    # bob's own upload lands in bob's namespace only
    ok = _upload(client, bob, _batch("batch-bob", [_record("b-1")]))
    assert ok.status_code == 200 and ok.json()["accepted"] == 1
    rows = db.scalars(select(HealthRecord)).all()
    assert {row.user_id for row in rows} == {alice_id, bob_id}
    bob_rows = [row for row in rows if row.user_id == bob_id]
    assert [row.client_record_id for row in bob_rows] == ["b-1"]


# --- GET /sync/changes --------------------------------------------------------


def test_changes_first_pull_returns_uploaded_records(client):
    tokens, headers = _register(client, "changes-first@example.com")
    _upload(client, headers, _batch("batch-1", _many("row-0", "row-1", "row-2")))
    response = client.get(CHANGES_URL, headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert set(payload) == {"changes", "next_cursor", "has_more", "server_time"}
    assert len(payload["changes"]) == 3
    assert payload["has_more"] is False
    assert payload["next_cursor"]
    change = payload["changes"][0]
    assert change["op"] == "upsert"
    assert change["record_id"] > 0 and change["changed_at"]
    assert change["record"]["user_id"] == tokens["user"]["id"]
    assert change["record"]["metric_type"] == "heart_rate"
    assert "client_record_id" not in change["record"]  # not part of the frozen read shape


def test_changes_pagination_resume_and_cursor_echo(client):
    _, headers = _register(client, "changes-pages@example.com")
    _upload(client, headers, _batch("batch-1", _many("row-0", "row-1", "row-2")))
    page1 = client.get(CHANGES_URL, params={"limit": 2}, headers=headers).json()
    assert len(page1["changes"]) == 2 and page1["has_more"] is True
    page2 = client.get(
        CHANGES_URL, params={"since": page1["next_cursor"], "limit": 2}, headers=headers
    ).json()
    assert len(page2["changes"]) == 1 and page2["has_more"] is False
    # re-polling past the end echoes the cursor instead of advancing it
    page3 = client.get(CHANGES_URL, params={"since": page2["next_cursor"]}, headers=headers).json()
    assert page3["changes"] == []
    assert page3["next_cursor"] == page2["next_cursor"]
    assert page3["has_more"] is False
    # an empty since is just the first pull again
    assert client.get(CHANGES_URL, params={"since": ""}, headers=headers).status_code == 200


def test_changes_rejects_malformed_and_foreign_axis_cursors(client):
    _, headers = _register(client, "changes-cursors@example.com")
    upload = _upload(client, headers, _batch("batch-1", [_record("row-1")]))
    bad = client.get(CHANGES_URL, params={"since": "not-a-cursor"}, headers=headers)
    assert bad.status_code == 422
    assert bad.json()["error"]["code"] == "validation_error"
    # the upload watermark is a different axis: using it here would skip
    # undelivered cross-device records, so the server refuses it
    wrong_axis = client.get(
        CHANGES_URL, params={"since": upload.json()["next_cursor"]}, headers=headers
    )
    assert wrong_axis.status_code == 422


def test_records_from_the_single_record_endpoint_appear_in_changes(client):
    _, headers = _register(client, "changes-single@example.com")
    created = client.post(
        "/api/v1/health/records",
        json={
            "metric_type": "weight",
            "measured_at": STAMP,
            "value_num": 70.0,
            "unit": "kg",
            "source_key": "manual",
        },
        headers=headers,
    )
    assert created.status_code == 201, created.text
    payload = client.get(CHANGES_URL, headers=headers).json()
    assert len(payload["changes"]) == 1
    assert payload["changes"][0]["record"]["metric_type"] == "weight"
