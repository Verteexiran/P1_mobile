"""Task A4: authentication behavior through API/integration tests.

Registration, duplicate identities, password login, session lifecycle,
password change, and the unauthorized boundary.
"""

from sqlalchemy import select

from app.models.user import User

EMAIL = "sara@example.com"
PASSWORD = "correct-horse"
NEW_PASSWORD = "even-better-pass"


def _signup(client, email=EMAIL, password=PASSWORD):
    return client.post(
        "/api/v1/auth/signup",
        json={"email": email, "password": password, "display_name": "Sara"},
    )


def _code_for(target):
    from app.services.otp_providers import get_otp_provider

    return get_otp_provider("email").last_code(target)


def _verify(client, email=EMAIL, code=None):
    return client.post(
        "/api/v1/auth/verify",
        json={"email": email, "code": code if code is not None else _code_for(email)},
    )


def _login(client, email=EMAIL, password=PASSWORD):
    return client.post("/api/v1/auth/login", json={"email": email, "password": password})


def _auth(tokens):
    return {"Authorization": f"Bearer {tokens['access_token']}"}


# --- Registration ------------------------------------------------------------


def test_email_registration_creates_pending_account(client):
    response = _signup(client)
    assert response.status_code == 201
    payload = response.json()
    assert payload["status"] == "pending_verification"
    assert payload["user"]["email"] == EMAIL
    assert payload["user"]["id"] > 0
    assert payload["verification"]["channel"] == "email"
    assert payload["verification"]["expires_in_seconds"] == 300  # 5 minutes


def test_phone_registration_uses_sms_channel(client):
    response = client.post(
        "/api/v1/auth/signup",
        json={"phone": "+989121234567", "password": PASSWORD},
    )
    assert response.status_code == 201
    payload = response.json()
    assert payload["verification"]["channel"] == "sms"
    assert payload["verification"]["target"] == "+989121234567"
    assert payload["user"]["phone"] == "+989121234567"


def test_duplicate_email_rejected_with_conflict(client):
    assert _signup(client).status_code == 201
    response = _signup(client)
    assert response.status_code == 409
    error = response.json()["error"]
    assert error["code"] == "conflict"
    assert "already registered" in error["message"]


def test_duplicate_phone_rejected_with_conflict(client):
    body = {"phone": "+989121234567", "password": PASSWORD}
    assert client.post("/api/v1/auth/signup", json=body).status_code == 201
    response = client.post("/api/v1/auth/signup", json=body)
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "conflict"


def test_signup_requires_exactly_one_identifier(client):
    both = client.post(
        "/api/v1/auth/signup",
        json={"email": EMAIL, "phone": "+989121234567", "password": PASSWORD},
    )
    neither = client.post("/api/v1/auth/signup", json={"password": PASSWORD})
    assert both.status_code == 422
    assert neither.status_code == 422
    assert both.json()["error"]["code"] == "validation_error"
    assert neither.json()["error"]["code"] == "validation_error"


# --- Verification ------------------------------------------------------------


def test_registration_response_never_contains_the_code(client):
    response = _signup(client)
    code = _code_for(EMAIL)
    assert code is not None and len(code) == 6 and code.isdigit()
    assert code not in response.text
    assert "code" not in response.json()["verification"]  # only channel/target/ttl


def test_password_is_stored_hashed_never_plaintext(client, db):
    _signup(client)
    user = db.scalar(select(User).where(User.email == EMAIL))
    assert user is not None and user.password_hash is not None
    assert user.password_hash.startswith("scrypt$")
    assert PASSWORD not in user.password_hash


def test_verify_with_correct_code_starts_session(client):
    _signup(client)
    response = _verify(client)
    assert response.status_code == 200
    payload = response.json()
    assert payload["user"]["email"] == EMAIL
    assert payload["tokens"]["token_type"] == "bearer"
    assert payload["tokens"]["expires_in"] == 900


def test_verify_rejects_bad_code_format(client):
    _signup(client)
    response = client.post("/api/v1/auth/verify", json={"email": EMAIL, "code": "12345"})
    assert response.status_code == 422


def test_unverified_account_cannot_login(client):
    _signup(client)
    response = _login(client)
    assert response.status_code == 401
    assert "not verified" in response.json()["error"]["message"]


# --- Login -------------------------------------------------------------------


def test_login_with_correct_password_returns_session(client):
    _signup(client)
    _verify(client)
    response = _login(client)
    assert response.status_code == 200
    assert response.json()["user"]["email"] == EMAIL
    assert "access_token" in response.json()["tokens"]


def test_login_with_incorrect_password_is_401(client):
    _signup(client)
    _verify(client)
    response = _login(client, password="wrong-password")
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"


def test_unknown_and_wrong_password_share_one_message(client):
    """No account-enumeration oracle beyond the documented 409."""
    _signup(client)
    _verify(client)
    wrong = _login(client, password="wrong-password")
    unknown = _login(client, email="nobody@example.com", password="whatever-123")
    assert wrong.status_code == unknown.status_code == 401
    assert wrong.json()["error"]["message"] == unknown.json()["error"]["message"]


# --- Sessions: refresh rotation, logout, revocation --------------------------


def _verified_session(client):
    _signup(client)
    return _verify(client).json()["tokens"]


def test_refresh_rotates_token_and_rejects_replay(client):
    tokens = _verified_session(client)
    first = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert first.status_code == 200
    assert first.json()["refresh_token"] != tokens["refresh_token"]
    replay = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert replay.status_code == 401  # replayed (revoked) token
    again = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": first.json()["refresh_token"]}
    )
    assert again.status_code == 200  # rotated token works exactly once


def test_logout_revokes_session_and_refresh_fails(client):
    tokens = _verified_session(client)
    headers = _auth(tokens)
    response = client.post("/api/v1/auth/logout", headers=headers)
    assert response.status_code == 200
    assert response.json()["status"] == "ok"
    refresh = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert refresh.status_code == 401
    assert refresh.json()["error"]["code"] == "unauthorized"


def test_logout_is_idempotent_and_access_token_expires_naturally(client):
    tokens = _verified_session(client)
    headers = _auth(tokens)
    assert client.post("/api/v1/auth/logout", headers=headers).status_code == 200
    # Access token stays valid until expiry (contract), so logout again → 200.
    assert client.post("/api/v1/auth/logout", headers=headers).status_code == 200


def test_expired_refresh_token_rejected(client, db):
    from datetime import UTC, datetime, timedelta

    from app.models.user import Session as UserSession

    tokens = _verified_session(client)
    row = db.scalar(select(UserSession).order_by(UserSession.id.desc()))
    row.expires_at = datetime.now(UTC) - timedelta(days=1)
    db.commit()
    response = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert response.status_code == 401


def test_password_change_requires_current_password(client):
    tokens = _verified_session(client)
    response = client.post(
        "/api/v1/auth/password/change",
        headers=_auth(tokens),
        json={"current_password": "wrong-password", "new_password": NEW_PASSWORD},
    )
    assert response.status_code == 401
    assert "incorrect" in response.json()["error"]["message"]


def test_password_change_updates_credentials_and_revokes_other_sessions(client):
    tokens_a = _verified_session(client)
    login_b = _login(client)
    tokens_b = login_b.json()["tokens"]
    response = client.post(
        "/api/v1/auth/password/change",
        headers=_auth(tokens_a),
        json={"current_password": PASSWORD, "new_password": NEW_PASSWORD},
    )
    assert response.status_code == 200
    # Other session (B) is revoked; current session (A) still refreshable.
    assert (
        client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens_b["refresh_token"]}
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens_a["refresh_token"]}
        ).status_code
        == 200
    )
    # New password works, old one does not.
    assert _login(client, password=NEW_PASSWORD).status_code == 200
    assert _login(client, password=PASSWORD).status_code == 401


# --- Unauthorized boundary ---------------------------------------------------


def test_missing_authorization_header_is_401(client):
    response = client.get("/api/v1/profile")
    assert response.status_code == 401
    error = response.json()["error"]
    assert error["code"] == "unauthorized"
    assert "Authorization" in error["message"]


def test_invalid_and_tampered_tokens_are_401(client):
    tokens = _verified_session(client)
    tampered = tokens["access_token"][:-3] + "aaa"
    for bad in ("dummy", tampered, "not.a.token"):
        response = client.get("/api/v1/profile", headers={"Authorization": f"Bearer {bad}"})
        assert response.status_code == 401
        assert response.json()["error"]["code"] == "unauthorized"


def test_valid_token_passes_the_auth_boundary(client, db):
    """A4 boundary check: a valid token reaches the handler (A5: profile read)."""
    from app.core.security import create_access_token
    from app.models.user import Session as UserSession

    _verified_session(client)
    session_row = db.scalar(select(UserSession).order_by(UserSession.id.desc()))
    token = create_access_token(session_row.user_id, session_row.id)
    response = client.get("/api/v1/profile", headers={"Authorization": f"Bearer {token}"})
    assert response.status_code == 200  # A5 implemented the profile handler
    assert response.json()["user_id"] == session_row.user_id
