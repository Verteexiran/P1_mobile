"""Task A10: device registry and health sources over the frozen A3 contract.

Identity comes only from the access token (ADR-0002). The registry stays
vendor-free: registration is idempotent per ``(user, external_id)``, foreign
ids read as 404 (never leak existence), known source keys are created on
first use (same rule as sync), and device status derives from the device's
latest stored record — no sync engine, no vendor logic.
"""

from datetime import UTC, datetime, timedelta

from sqlalchemy import func, select

from app.core.security import create_access_token
from app.models.health import Device, HealthRecord, HealthSource
from app.models.user import User
from app.repositories.health_source_repository import KNOWN_SOURCES, HealthSourceRepository

DEVICES_URL = "/api/v1/devices"
SOURCES_URL = "/api/v1/devices/sources"

DEVICE_KEYS = {"id", "name", "external_id", "source", "created_at", "updated_at"}
SOURCE_KEYS = {"id", "key", "display_name"}
STATUS_KEYS = {"device_id", "status", "last_sync_at", "source_key", "message"}


def _register(client, email):
    """Signup + verify a fresh account; return the tokens and auth headers."""
    from app.services.otp_providers import get_otp_provider

    assert client.post("/api/v1/auth/signup", json={"email": email, "password": "correct-horse"})
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return tokens, {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _user_id(db, email) -> int:
    return db.scalar(select(User.id).where(User.email == email))


def _post(client, headers, **fields):
    body = {"source_key": "manual", **fields}
    return client.post(DEVICES_URL, json=body, headers=headers)


def _seed_sources(db) -> None:
    """The test database is built by ``create_all`` (not migrations), so the
    A6 seed rows may not exist here — materialize them the way A6 does."""
    repo = HealthSourceRepository(db)
    for key, display in KNOWN_SOURCES:
        repo.get_or_create(key, display)
    db.commit()


def _record(db, *, user_id, device_id, measured_at) -> None:
    """Insert one raw record for the device at ``measured_at`` (naive UTC)."""
    db.add(
        HealthRecord(
            user_id=user_id,
            metric_type="steps",
            value_num=1000.0,
            unit="steps",
            measured_at=measured_at,
            source_id=None,
            device_id=device_id,
        )
    )
    db.commit()


def _naive_now() -> datetime:
    return datetime.now(UTC).replace(tzinfo=None)


# --- Authentication boundary -------------------------------------------------


def test_device_routes_require_a_token(client):
    assert client.post(DEVICES_URL, json={"source_key": "manual"}).status_code == 401
    assert client.get(DEVICES_URL).status_code == 401
    assert client.get(SOURCES_URL).status_code == 401
    assert client.get(f"{DEVICES_URL}/1").status_code == 401
    assert client.get(f"{DEVICES_URL}/1/status").status_code == 401


def test_forged_token_is_rejected(client):
    headers = {"Authorization": "Bearer not.a.token"}
    assert client.get(DEVICES_URL, headers=headers).status_code == 401
    assert _post(client, headers).status_code == 401


# --- Registration ------------------------------------------------------------


def test_register_returns_the_canonical_shape(client, db):
    _seed_sources(db)
    _, headers = _register(client, "register@example.com")
    response = _post(client, headers, name="Pixel 9", external_id="px-1")
    assert response.status_code == 201, response.text
    payload = response.json()
    assert set(payload) == DEVICE_KEYS
    assert payload["name"] == "Pixel 9" and payload["external_id"] == "px-1"
    assert set(payload["source"]) == SOURCE_KEYS
    assert payload["source"]["key"] == "manual"
    assert payload["source"]["display_name"] == "Manual entry"
    assert payload["id"] > 0 and payload["created_at"] and payload["updated_at"]

    stored = db.get(Device, payload["id"])
    assert stored is not None and stored.external_id == "px-1"


def test_register_is_idempotent_per_external_id(client, db):
    _seed_sources(db)
    _, headers = _register(client, "idem@example.com")
    first = _post(client, headers, name="Pixel 9", external_id="px-1")
    second = _post(client, headers, name="Renamed", external_id="px-1")
    assert first.status_code == 201 and second.status_code == 200
    assert first.json()["id"] == second.json()["id"]
    assert second.json()["name"] == "Pixel 9"  # replay returns the stored row
    count = db.scalar(select(func.count()).select_from(Device))
    assert count == 1


def test_register_without_external_id_creates_distinct_rows(client, db):
    _seed_sources(db)
    _, headers = _register(client, "noid@example.com")
    first = _post(client, headers, name="Manual phone")
    second = _post(client, headers, name="Manual phone")
    assert first.status_code == 201 and second.status_code == 201
    assert first.json()["id"] != second.json()["id"]


def test_register_rejects_an_unknown_source_key(client, db):
    _seed_sources(db)
    _, headers = _register(client, "badsource@example.com")
    response = _post(client, headers, source_key="fitbit")
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"
    assert db.scalar(select(func.count()).select_from(Device)) == 0


def test_register_rejects_a_blank_source_key(client):
    _, headers = _register(client, "blanksource@example.com")
    response = _post(client, headers, source_key="")
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "validation_error"


def test_known_source_keys_are_created_on_first_use(client, db):
    """Fresh databases behave like production (which is seeded by migration)."""


# --- Listing -----------------------------------------------------------------


def test_list_returns_a_bounded_page_of_my_devices(client):
    _, headers = _register(client, "list@example.com")
    _post(client, headers, name="One", external_id="d-1")
    _post(client, headers, name="Two", external_id="d-2")
    response = client.get(DEVICES_URL, headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert [item["name"] for item in payload["items"]] == ["One", "Two"]
    assert payload["page"] == {"limit": 100, "offset": 0, "has_more": False, "total": 2}
    assert all(set(item) == DEVICE_KEYS for item in payload["items"])

    page = client.get(DEVICES_URL, params={"limit": 1}, headers=headers).json()
    assert page["page"] == {"limit": 1, "offset": 0, "has_more": True, "total": 2}


def test_list_pagination_bounds_are_validated(client):
    _, headers = _register(client, "bounds@example.com")
    assert client.get(DEVICES_URL, params={"limit": 0}, headers=headers).status_code == 422
    assert client.get(DEVICES_URL, params={"offset": -1}, headers=headers).status_code == 422


def test_devices_are_isolated_between_users(client):
    _, victim_headers = _register(client, "devvictim@example.com")
    _, attacker_headers = _register(client, "devattacker@example.com")
    created = _post(client, victim_headers, external_id="d-1").json()

    listing = client.get(DEVICES_URL, headers=attacker_headers).json()
    assert listing["items"] == [] and listing["page"]["total"] == 0
    assert client.get(f"{DEVICES_URL}/{created['id']}", headers=attacker_headers).status_code == 404
    status = client.get(f"{DEVICES_URL}/{created['id']}/status", headers=attacker_headers)
    assert status.status_code == 404


# --- Health sources ----------------------------------------------------------


def test_list_sources_returns_the_registered_vocabulary(client, db):
    _seed_sources(db)
    _, headers = _register(client, "sources@example.com")
    response = client.get(SOURCES_URL, headers=headers)
    assert response.status_code == 200
    items = response.json()["items"]
    assert {item["key"] for item in items} >= {"manual", "apple_health", "google_fit"}
    assert all(set(item) == SOURCE_KEYS for item in items)


def test_list_sources_reflects_keys_created_on_first_use(client):
    """Registration materializes known keys, so an unseeded list is not empty."""
    _, headers = _register(client, "freshevoc@example.com")
    _post(client, headers, source_key="manual")
    items = client.get(SOURCES_URL, headers=headers).json()["items"]
    assert [item["key"] for item in items] == ["manual"]


# --- One device and status ---------------------------------------------------


def test_get_one_device_returns_the_stored_row(client):
    _, headers = _register(client, "getone@example.com")
    created = _post(client, headers, name="Pixel 9", external_id="px-1").json()
    response = client.get(f"{DEVICES_URL}/{created['id']}", headers=headers)
    assert response.status_code == 200
    assert response.json() == created


def test_get_unknown_device_is_404(client):
    _, headers = _register(client, "devmissing@example.com")
    response = client.get(f"{DEVICES_URL}/999999", headers=headers)
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "not_found"


def test_status_is_never_synced_before_any_record(client):
    _, headers = _register(client, "neversynced@example.com")
    device = _post(client, headers, external_id="d-1").json()
    response = client.get(f"{DEVICES_URL}/{device['id']}/status", headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert set(payload) == STATUS_KEYS
    assert payload["device_id"] == device["id"]
    assert payload["status"] == "never_synced"
    assert payload["last_sync_at"] is None
    assert payload["source_key"] == "manual"


def test_status_is_synced_for_a_recent_record(client, db):
    _, headers = _register(client, "synced@example.com")
    device = _post(client, headers, external_id="d-1").json()
    _record(
        db,
        user_id=_user_id(db, "synced@example.com"),
        device_id=device["id"],
        measured_at=_naive_now() - timedelta(hours=1),
    )
    payload = client.get(f"{DEVICES_URL}/{device['id']}/status", headers=headers).json()
    assert payload["status"] == "synced"
    assert payload["last_sync_at"] is not None


def test_status_is_stale_when_the_latest_record_is_old(client, db):
    _, headers = _register(client, "stale@example.com")
    device = _post(client, headers, external_id="d-1").json()
    _record(
        db,
        user_id=_user_id(db, "stale@example.com"),
        device_id=device["id"],
        measured_at=_naive_now() - timedelta(days=10),
    )
    payload = client.get(f"{DEVICES_URL}/{device['id']}/status", headers=headers).json()
    assert payload["status"] == "stale"
    assert payload["last_sync_at"] is not None

    _, headers = _register(client, "autocreate@example.com")
    response = _post(client, headers, source_key="google_fit", external_id="gf-1")
    assert response.status_code == 201, response.text
    source = db.scalar(select(HealthSource).where(HealthSource.key == "google_fit"))
    assert source is not None and source.display_name == "Google Fit"


def test_token_for_a_deleted_account_is_unauthorized(client):
    headers = {"Authorization": f"Bearer {create_access_token(999_999, 1)}"}
    assert client.get(DEVICES_URL, headers=headers).status_code == 401
    assert _post(client, headers).status_code == 401
