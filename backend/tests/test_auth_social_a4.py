"""Task A4: social login (Google/Apple) — server-side validation boundary."""

import json
import time

from sqlalchemy import select

from app.core.config import settings
from app.models.user import Identity, User
from app.services.social_providers import (
    DevHmacSocialProvider,
    SocialTokenError,
    get_social_provider,
    sign_dev_social_token,
)

GOOGLE_ISSUER = settings.google_issuer
GOOGLE_AUDIENCE = settings.google_client_id
GOOGLE_SECRET = settings.google_dev_token_secret
APPLE_ISSUER = settings.apple_issuer
APPLE_AUDIENCE = settings.apple_client_id
APPLE_SECRET = settings.apple_dev_token_secret


def _claims(
    sub="google-user-1",
    email="social@example.com",
    email_verified=True,
    issuer=GOOGLE_ISSUER,
    audience=GOOGLE_AUDIENCE,
    exp_offset=300,
    name="Social Sara",
):
    return {
        "iss": issuer,
        "aud": audience,
        "sub": sub,
        "exp": int(time.time()) + exp_offset,
        "email": email,
        "email_verified": email_verified,
        "name": name,
    }


def _token(claims, secret=GOOGLE_SECRET):
    return sign_dev_social_token(claims, secret)


def _social(client, id_token, provider="google"):
    return client.post("/api/v1/auth/social", json={"provider": provider, "id_token": id_token})


def _signup_password_account(client, email="social@example.com"):
    return client.post("/api/v1/auth/signup", json={"email": email, "password": "correct-horse"})


# --- Happy paths -------------------------------------------------------------


def test_google_signin_creates_verified_account(client, db):
    response = _social(client, _token(_claims()))
    assert response.status_code == 200
    payload = response.json()
    assert payload["user"]["email"] == "social@example.com"
    assert payload["tokens"]["token_type"] == "bearer"
    user = db.scalar(select(User).where(User.email == "social@example.com"))
    assert user is not None
    assert user.verified_at is not None  # provider vouched for the identity
    assert user.password_hash is None  # social-only account has no password
    identity = db.scalar(select(Identity))
    assert identity is not None
    assert identity.provider == "google"
    assert identity.provider_user_id == "google-user-1"


def test_apple_signin_creates_account(client, db):
    claims = _claims(
        sub="apple-user-9",
        email="apple-user@privaterelay.appleid.com",
        issuer=APPLE_ISSUER,
        audience=APPLE_AUDIENCE,
    )
    response = _social(client, _token(claims, APPLE_SECRET), provider="apple")
    assert response.status_code == 200
    assert response.json()["user"]["email"] == "apple-user@privaterelay.appleid.com"
    identity = db.scalar(select(Identity))
    assert identity.provider == "apple"


def test_repeat_signin_returns_the_same_account(client, db):
    first = _social(client, _token(_claims()))
    second = _social(client, _token(_claims()))
    assert first.status_code == second.status_code == 200
    assert first.json()["user"]["id"] == second.json()["user"]["id"]
    assert len(db.scalars(select(User)).all()) == 1  # no duplicate account
    assert len(db.scalars(select(Identity)).all()) == 1


def test_social_only_account_cannot_password_login(client):
    assert _social(client, _token(_claims())).status_code == 200
    response = client.post(
        "/api/v1/auth/login",
        json={"email": "social@example.com", "password": "correct-horse"},
    )
    assert response.status_code == 401


# --- Validation failures -----------------------------------------------------


def test_bad_signature_rejected(client):
    response = _social(client, _token(_claims(), secret="attacker-secret"))
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"


def test_expired_token_rejected(client):
    response = _social(client, _token(_claims(exp_offset=-60)))
    assert response.status_code == 401


def test_wrong_audience_rejected(client):
    response = _social(client, _token(_claims(audience="some-other-app")))
    assert response.status_code == 401


def test_wrong_issuer_rejected(client):
    response = _social(client, _token(_claims(issuer="https://evil.example.com")))
    assert response.status_code == 401


def test_malformed_and_empty_tokens_rejected(client):
    for bad in ("not-a-token", "", "a.b.c.d"):
        response = _social(client, bad)
        assert response.status_code in (401, 422), bad


def test_unknown_provider_rejected(client):
    response = _social(client, _token(_claims()), provider="github")
    assert response.status_code == 422  # contract allows only google|apple


# --- Unsafe linking is refused ----------------------------------------------


def test_verified_email_matching_a_password_account_is_409(client, db):
    """No auto-link: a social identity can never take over an existing account."""
    assert _signup_password_account(client).status_code == 201
    response = _social(client, _token(_claims(email="social@example.com")))
    assert response.status_code == 409
    error = response.json()["error"]
    assert error["code"] == "conflict"
    assert "sign in with your password" in error["message"]
    # The existing account is untouched and no identity was attached to it.
    user = db.scalar(select(User).where(User.email == "social@example.com"))
    assert user.password_hash is not None
    assert user.verified_at is None
    assert db.scalars(select(Identity)).all() == []


def test_unverified_email_claim_is_not_attached_to_the_account(client, db):
    """An unverified email claim must never be trusted as an identity."""
    assert _signup_password_account(client).status_code == 201
    response = _social(client, _token(_claims(email="social@example.com", email_verified=False)))
    assert response.status_code == 200
    created = db.get(User, response.json()["user"]["id"])
    assert created.email is None  # unverified claim dropped, not linked
    assert len(db.scalars(select(User)).all()) == 2


def test_social_login_is_rate_limited(client):
    token = _token(_claims(sub="flood-user"))
    statuses = [_social(client, token).status_code for _ in range(settings.login_max_attempts)]
    assert set(statuses) == {200}
    blocked = _social(client, token)
    assert blocked.status_code == 429
    assert "Too many social login attempts" in blocked.json()["error"]["message"]


# --- Provider unit checks (validation boundary in isolation) -----------------


def test_provider_rejects_tampered_payload():
    provider = get_social_provider("google")
    token = _token(_claims())
    payload_b64, signature = token.split(".")
    forged_claims = dict(_claims(sub="someone-else"))
    import base64

    forged = base64.urlsafe_b64encode(json.dumps(forged_claims).encode()).decode().rstrip("=")
    try:
        provider.verify_token(f"{forged}.{signature}")
        raise AssertionError("tampered payload was accepted")
    except SocialTokenError:
        pass
    assert payload_b64  # sanity: original token was well-formed


def test_provider_requires_a_subject():
    provider = get_social_provider("google")
    claims = _claims()
    claims.pop("sub")
    try:
        provider.verify_token(sign_dev_social_token(claims, GOOGLE_SECRET))
        raise AssertionError("token without sub was accepted")
    except SocialTokenError as exc:
        assert "subject" in str(exc)


def test_dev_provider_is_the_offline_implementation():
    assert isinstance(get_social_provider("google"), DevHmacSocialProvider)
    assert isinstance(get_social_provider("apple"), DevHmacSocialProvider)
