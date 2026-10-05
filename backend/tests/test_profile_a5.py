"""Task A5: user profile system through API/integration tests.

Covers the whole success condition — create, read, update (including partial),
the authentication boundary, cross-user isolation, validation of impossible
data, auditability, and persistence. Identity always comes from the access
token, so the "cross-user" tests prove that the token — never the request body —
selects the target profile (ADR-0002).
"""

from sqlalchemy import inspect, select

from app.core.security import create_access_token
from app.models.user import UserProfile
from app.schemas.profile import ProfileUpdate
from app.services.profile_service import (
    canonical_height_cm,
    canonical_measurements,
    canonical_weight_kg,
)

PROFILE_URL = "/api/v1/profile"
PASSWORD = "correct-horse"

FULL_PROFILE = {
    "name": "Sara",
    "age": 34,
    "gender": "female",
    "height": 168.0,
    "height_unit": "cm",
    "weight": 62.5,
    "weight_unit": "kg",
    "locale": "fa-IR",
    "timezone": "Asia/Tehran",
}


def _register(client, email, display_name=None, password=PASSWORD):
    """Signup + verify a fresh account; return the tokens and auth headers."""
    from app.services.otp_providers import get_otp_provider

    payload = {"email": email, "password": password}
    if display_name is not None:
        payload["display_name"] = display_name
    assert client.post("/api/v1/auth/signup", json=payload).status_code == 201
    code = get_otp_provider("email").last_code(email)
    response = client.post("/api/v1/auth/verify", json={"email": email, "code": code})
    assert response.status_code == 200, response.text
    tokens = response.json()
    return tokens, {"Authorization": f"Bearer {tokens['tokens']['access_token']}"}


def _row(db, user_id):
    """Read the raw profile row (freshly, ignoring the ORM identity map)."""
    db.expire_all()
    return db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))


# --- Authentication boundary -------------------------------------------------


def test_profile_read_requires_a_token(client):
    response = client.get(PROFILE_URL)
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"


def test_profile_write_requires_a_token(client):
    for method in (client.patch, client.put):
        response = method(PROFILE_URL, json={"age": 30})
        assert response.status_code == 401, method.__name__
        assert response.json()["error"]["code"] == "unauthorized"


def test_forged_token_is_rejected(client):
    response = client.get(PROFILE_URL, headers={"Authorization": "Bearer not.a.token"})
    assert response.status_code == 401


def test_token_for_a_deleted_account_is_unauthorized(client):
    """A well-signed token whose account no longer exists is refused."""
    token = create_access_token(999_999, 1)
    response = client.get(PROFILE_URL, headers={"Authorization": f"Bearer {token}"})
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"


# --- Create / read -----------------------------------------------------------


def test_first_read_provisions_an_empty_profile(client, db):
    tokens, headers = _register(client, "new@example.com")
    response = client.get(PROFILE_URL, headers=headers)
    assert response.status_code == 200
    payload = response.json()
    assert payload["user_id"] == tokens["user"]["id"]
    assert payload["age"] is None and payload["gender"] is None
    assert payload["height"] is None and payload["height_unit"] is None
    assert payload["weight"] is None and payload["weight_unit"] is None
    assert payload["locale"] is None and payload["timezone"] is None
    assert payload["created_at"] and payload["updated_at"]


def test_first_read_persists_the_profile_row(client, db):
    tokens, headers = _register(client, "persist@example.com")
    assert _row(db, tokens["user"]["id"]) is None
    client.get(PROFILE_URL, headers=headers)
    row = _row(db, tokens["user"]["id"])
    assert row is not None and row.user_id == tokens["user"]["id"]


def test_new_profile_exposes_the_account_display_name(client):
    _, headers = _register(client, "named@example.com", display_name="Sara")
    payload = client.get(PROFILE_URL, headers=headers).json()
    assert payload["name"] == "Sara"
    assert payload["display_name"] == "Sara"
    assert payload["email"] == "named@example.com"


def test_put_creates_a_full_profile(client):
    _, headers = _register(client, "create@example.com")
    response = client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    assert response.status_code == 200, response.text
    payload = response.json()
    for field, value in FULL_PROFILE.items():
        assert payload[field] == value, field


def test_created_profile_uses_the_frozen_response_shape(client):
    _, headers = _register(client, "shape@example.com")
    payload = client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers).json()
    assert set(payload) == {
        "user_id",
        "email",
        "phone",
        "name",
        "display_name",
        "age",
        "gender",
        "height",
        "height_unit",
        "weight",
        "weight_unit",
        "locale",
        "timezone",
        "created_at",
        "updated_at",
    }


def test_read_returns_every_stored_field(client, db):
    tokens, headers = _register(client, "read@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    payload = client.get(PROFILE_URL, headers=headers).json()
    assert payload["age"] == 34
    assert payload["gender"] == "female"
    assert payload["height"] == 168.0 and payload["height_unit"] == "cm"
    assert payload["weight"] == 62.5 and payload["weight_unit"] == "kg"
    assert payload["locale"] == "fa-IR" and payload["timezone"] == "Asia/Tehran"
    # ... and the values really are in the database, not just the response.
    row = _row(db, tokens["user"]["id"])
    assert (row.age, row.gender) == (34, "female")
    assert (row.height_value, row.height_unit) == (168.0, "cm")
    assert (row.weight_value, row.weight_unit) == (62.5, "kg")


# --- Partial update behaviour ------------------------------------------------


def test_patch_updates_only_the_fields_sent(client, db):
    tokens, headers = _register(client, "patch@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    payload = client.patch(PROFILE_URL, json={"age": 35}, headers=headers).json()
    assert payload["age"] == 35
    assert payload["gender"] == "female"  # untouched
    assert payload["height"] == 168.0 and payload["height_unit"] == "cm"
    assert payload["locale"] == "fa-IR"


def test_update_keeps_every_other_field(client, db):
    tokens, headers = _register(client, "keep@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    client.patch(PROFILE_URL, json={"timezone": "Europe/Berlin"}, headers=headers)
    row = _row(db, tokens["user"]["id"])
    assert row.timezone == "Europe/Berlin"
    assert (row.age, row.gender) == (34, "female")
    assert (row.height_value, row.height_unit, row.weight_value) == (168.0, "cm", 62.5)


def test_explicit_null_clears_a_field(client, db):
    tokens, headers = _register(client, "clear@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    payload = client.patch(PROFILE_URL, json={"locale": None}, headers=headers).json()
    assert payload["locale"] is None
    assert payload["timezone"] == "Asia/Tehran"
    assert _row(db, tokens["user"]["id"]).locale is None


def test_clearing_a_measurement_clears_its_unit(client, db):
    tokens, headers = _register(client, "clearmeasure@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    body = {"height": None, "height_unit": None}
    payload = client.patch(PROFILE_URL, json=body, headers=headers).json()
    assert payload["height"] is None and payload["height_unit"] is None
    assert payload["weight"] == 62.5  # the weight pair is untouched
    row = _row(db, tokens["user"]["id"])
    assert (row.height_value, row.height_unit) == (None, None)


def test_put_and_patch_have_the_same_semantics(client):
    _, put_headers = _register(client, "puta@example.com")
    _, patch_headers = _register(client, "patchb@example.com")
    via_put = client.put(PROFILE_URL, json={"name": "Sara", "age": 30}, headers=put_headers)
    via_patch = client.patch(PROFILE_URL, json={"name": "Sara", "age": 30}, headers=patch_headers)
    assert via_put.status_code == via_patch.status_code == 200
    assert via_put.json()["age"] == via_patch.json()["age"] == 30
    assert via_put.json()["name"] == via_patch.json()["name"] == "Sara"


def test_name_and_display_name_are_the_same_field(client):
    _, headers = _register(client, "alias@example.com")
    payload = client.patch(PROFILE_URL, json={"name": "Sara"}, headers=headers).json()
    assert (payload["name"], payload["display_name"]) == ("Sara", "Sara")
    payload = client.patch(PROFILE_URL, json={"display_name": "Ali"}, headers=headers).json()
    assert (payload["name"], payload["display_name"]) == ("Ali", "Ali")
    payload = client.patch(
        PROFILE_URL, json={"name": "Sara", "display_name": "Sara"}, headers=headers
    ).json()
    assert payload["name"] == "Sara"


def test_conflicting_name_and_display_name_is_rejected(client):
    _, headers = _register(client, "conflict@example.com")
    response = client.patch(
        PROFILE_URL, json={"name": "Sara", "display_name": "Ali"}, headers=headers
    )
    assert response.status_code == 422


# --- Cross-user isolation ----------------------------------------------------


def test_update_body_never_carries_identity():
    assert "user_id" not in ProfileUpdate.model_fields


def test_update_rejects_client_supplied_user_id(client, db):
    victim_tokens, victim_headers = _register(client, "victim@example.com")
    _, attacker_headers = _register(client, "attacker@example.com")
    client.put(PROFILE_URL, json={"age": 30}, headers=victim_headers)

    response = client.patch(
        PROFILE_URL,
        json={"user_id": victim_tokens["user"]["id"], "age": 99},
        headers=attacker_headers,
    )
    assert response.status_code == 422
    assert "user_id" in response.text
    assert _row(db, victim_tokens["user"]["id"]).age == 30  # untouched


def test_read_never_returns_another_users_profile(client):
    victim_tokens, victim_headers = _register(client, "readvictim@example.com")
    attacker_tokens, attacker_headers = _register(client, "readattacker@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=victim_headers)

    payload = client.get(PROFILE_URL, headers=attacker_headers).json()
    assert payload["user_id"] == attacker_tokens["user"]["id"]
    assert payload["user_id"] != victim_tokens["user"]["id"]
    assert payload["age"] is None and payload["email"] == "readattacker@example.com"


def test_write_never_touches_another_users_profile(client, db):
    victim_tokens, victim_headers = _register(client, "writevictim@example.com")
    attacker_tokens, attacker_headers = _register(client, "writeattacker@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=victim_headers)

    client.patch(PROFILE_URL, json={"age": 44, "name": "Mallory"}, headers=attacker_headers)

    victim = _row(db, victim_tokens["user"]["id"])
    attacker = _row(db, attacker_tokens["user"]["id"])
    assert (victim.age, victim.height_value) == (34, 168.0)
    assert (attacker.age, attacker.height_value) == (44, None)
    assert attacker.user_id != victim.user_id


# --- Validation --------------------------------------------------------------


def test_empty_update_body_is_rejected(client):
    _, headers = _register(client, "empty@example.com")
    for method in (client.patch, client.put):
        response = method(PROFILE_URL, json={}, headers=headers)
        assert response.status_code == 422, method.__name__
        assert "at least one field" in response.text


def test_age_must_be_within_the_plausible_range(client):
    _, headers = _register(client, "agerange@example.com")
    for payload in ({"age": -1}, {"age": 999}, {"age": "thirty"}):
        response = client.patch(PROFILE_URL, json=payload, headers=headers)
        assert response.status_code == 422, payload


def test_oldest_plausible_ages_and_boundary_values_are_accepted(client):
    _, headers = _register(client, "ageok@example.com")
    for age in (0, 110, 130):
        response = client.patch(PROFILE_URL, json={"age": age}, headers=headers)
        assert response.status_code == 200, age
        assert response.json()["age"] == age


def test_gender_must_be_a_known_category(client):
    _, headers = _register(client, "gender@example.com")
    assert client.patch(PROFILE_URL, json={"gender": "female"}, headers=headers).status_code == 200
    response = client.patch(PROFILE_URL, json={"gender": "robot"}, headers=headers)
    assert response.status_code == 422


def test_measurement_value_requires_its_unit(client):
    _, headers = _register(client, "nounit@example.com")
    for payload in ({"height": 180.0}, {"weight": 70.0}):
        response = client.patch(PROFILE_URL, json=payload, headers=headers)
        assert response.status_code == 422, payload
        assert "unit" in response.text


def test_unit_requires_its_value(client):
    _, headers = _register(client, "novalue@example.com")
    for payload in ({"height_unit": "in"}, {"weight_unit": "lb"}):
        response = client.patch(PROFILE_URL, json=payload, headers=headers)
        assert response.status_code == 422, payload
        assert "unit" in response.text


def test_impossible_heights_are_rejected(client):
    _, headers = _register(client, "tall@example.com")
    impossible = [
        {"height": 5.0, "height_unit": "m"},  # a 5-metre person
        {"height": 1000.0, "height_unit": "cm"},
        {"height": 5000.0, "height_unit": "in"},
        {"height": -170.0, "height_unit": "cm"},
        {"height": 170.0, "height_unit": "parsec"},
    ]
    for payload in impossible:
        response = client.patch(PROFILE_URL, json=payload, headers=headers)
        assert response.status_code == 422, payload


def test_impossible_weights_are_rejected(client):
    _, headers = _register(client, "heavy@example.com")
    impossible = [
        {"weight": 1000.0, "weight_unit": "kg"},
        {"weight": 5000.0, "weight_unit": "lb"},
        {"weight": -70.0, "weight_unit": "kg"},
        {"weight": 70.0, "weight_unit": "stone"},
    ]
    for payload in impossible:
        response = client.patch(PROFILE_URL, json=payload, headers=headers)
        assert response.status_code == 422, payload


def test_imperial_units_are_accepted(client):
    _, headers = _register(client, "imperial@example.com")
    body = {"height": 66.0, "height_unit": "in", "weight": 140.0, "weight_unit": "lb"}
    response = client.patch(PROFILE_URL, json=body, headers=headers)
    assert response.status_code == 200, response.text
    payload = response.json()
    assert payload["height"] == 66.0 and payload["height_unit"] == "in"
    assert payload["weight"] == 140.0 and payload["weight_unit"] == "lb"


def test_no_clinical_judgement_is_applied(client):
    """Only physically-impossible values are refused — a low but real
    weight and an advanced age pass validation (analytics decide the rest)."""
    _, headers = _register(client, "noclinic@example.com")
    body = {"age": 110, "weight": 45.0, "weight_unit": "kg"}
    response = client.patch(PROFILE_URL, json=body, headers=headers)
    assert response.status_code == 200, response.text


def test_rejected_update_leaves_the_profile_unchanged(client, db):
    tokens, headers = _register(client, "unchanged@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    response = client.patch(
        PROFILE_URL, json={"age": 999, "height": 5.0, "height_unit": "m"}, headers=headers
    )
    assert response.status_code == 422
    row = _row(db, tokens["user"]["id"])
    assert row.age == 34 and row.height_value == 168.0


# --- Auditability and persistence --------------------------------------------


def test_created_at_is_stable_and_updated_at_advances(client):
    _, headers = _register(client, "audit@example.com")
    first = client.get(PROFILE_URL, headers=headers).json()
    assert first["created_at"] and first["updated_at"]
    second = client.patch(PROFILE_URL, json={"age": 36}, headers=headers).json()
    assert second["created_at"] == first["created_at"]
    assert second["updated_at"] >= first["updated_at"]


def test_profile_response_never_contains_credentials(client):
    _, headers = _register(client, "nocreds@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    assert "hash" not in client.get(PROFILE_URL, headers=headers).text.lower()
    for response in (
        client.patch(PROFILE_URL, json={"age": 37}, headers=headers),
        client.put(PROFILE_URL, json={"age": 37}, headers=headers),
    ):
        assert response.status_code == 200
        text = response.text.lower()
        assert "password" not in text and "hash" not in text
        body = response.json()
        assert "password" not in body and "password_hash" not in body


def test_profile_survives_logout_and_login(client):
    _, headers = _register(client, "survive@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    logout = client.post("/api/v1/auth/logout", headers=headers)
    assert logout.status_code == 200
    assert logout.json()["status"] == "ok"

    login = client.post(
        "/api/v1/auth/login",
        json={"email": "survive@example.com", "password": PASSWORD},
    )
    assert login.status_code == 200, login.text
    fresh = {"Authorization": f"Bearer {login.json()['tokens']['access_token']}"}
    payload = client.get(PROFILE_URL, headers=fresh).json()
    assert payload["age"] == 34 and payload["gender"] == "female"
    assert payload["height"] == 168.0 and payload["weight"] == 62.5


def test_update_is_visible_to_a_new_session(client):
    _, headers = _register(client, "newsession@example.com")
    client.put(PROFILE_URL, json=FULL_PROFILE, headers=headers)
    login = client.post(
        "/api/v1/auth/login",
        json={"email": "newsession@example.com", "password": PASSWORD},
    )
    fresh = {"Authorization": f"Bearer {login.json()['tokens']['access_token']}"}
    client.patch(PROFILE_URL, json={"age": 40}, headers=fresh)
    assert client.get(PROFILE_URL, headers=fresh).json()["age"] == 40


def test_migrated_schema_carries_the_a5_columns(db):
    columns = {col["name"] for col in inspect(db.bind).get_columns("user_profiles")}
    expected = {"age", "gender", "height_value", "height_unit", "weight_value", "weight_unit"}
    assert expected <= columns


def test_canonical_helpers_convert_units():
    assert canonical_height_cm(168.0, "cm") == 168.0
    assert canonical_height_cm(1.8, "m") == 180.0
    assert canonical_height_cm(66.0, "in") == round(66.0 * 2.54, 4)
    assert canonical_weight_kg(62.5, "kg") == 62.5
    assert canonical_weight_kg(140.0, "lb") == round(140.0 * 0.45359237, 4)
    assert canonical_height_cm(None, None) is None
    assert canonical_weight_kg(None, None) is None


def test_canonical_measurements_read_a_profile_row():
    row = UserProfile(
        user_id=1, height_value=66.0, height_unit="in", weight_value=140.0, weight_unit="lb"
    )
    assert canonical_measurements(row) == {
        "height_cm": round(66.0 * 2.54, 4),
        "weight_kg": round(140.0 * 0.45359237, 4),
    }
    assert canonical_measurements(UserProfile(user_id=2)) == {
        "height_cm": None,
        "weight_kg": None,
    }
