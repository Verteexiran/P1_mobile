"""Task A4: OTP lifecycle — expiry, one-time use, attempts, cooldown, hashing."""

from datetime import UTC, datetime, timedelta

from sqlalchemy import select

from app.core.config import settings
from app.models.user import VerificationCode
from app.services.otp_providers import get_otp_provider

EMAIL = "otp@example.com"
PASSWORD = "correct-horse"


def _signup(client, email=EMAIL):
    return client.post("/api/v1/auth/signup", json={"email": email, "password": PASSWORD})


def _code_for(target=EMAIL):
    return get_otp_provider("email").last_code(target)


def _verify(client, code, email=EMAIL):
    return client.post("/api/v1/auth/verify", json={"email": email, "code": code})


def _active_code_row(db, target=EMAIL):
    return db.scalar(
        select(VerificationCode)
        .where(VerificationCode.target == target)
        .order_by(VerificationCode.id.desc())
    )


def _expire_active_code(db, target=EMAIL):
    """Backdate the newest code's expiry into the past (simulated 5-min lapse)."""
    row = _active_code_row(db, target)
    row.expires_at = datetime.now(UTC) - timedelta(seconds=1)
    db.commit()


def test_settings_encode_the_contract(client):
    assert settings.otp_ttl_seconds == 300  # 5 minutes
    assert settings.otp_max_attempts == 5
    assert settings.otp_resend_cooldown_seconds == 60


def test_code_is_six_digits_and_never_returned(client):
    assert _signup(client).status_code == 201
    code = _code_for()
    assert len(code) == 6 and code.isdigit()
    response = client.post("/api/v1/auth/verify", json={"email": EMAIL, "code": code})
    assert code not in response.text  # success response carries tokens, not the code


def test_code_stored_hashed_not_plaintext(client, db):
    _signup(client)
    code = _code_for()
    row = _active_code_row(db)
    assert row is not None
    assert row.code_hash != code
    assert code not in row.code_hash
    assert len(row.code_hash) == 64  # HMAC-SHA256 hex
    assert code not in repr(row.__dict__)


def test_incorrect_code_rejected_401(client):
    _signup(client)
    wrong = "000000" if _code_for() != "000000" else "111111"
    response = _verify(client, wrong)
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "unauthorized"
    assert response.json()["error"]["message"] == "Invalid or expired verification code."


def test_expired_code_rejected_401(client, db):
    _signup(client)
    code = _code_for()
    _expire_active_code(db)
    response = _verify(client, code)
    assert response.status_code == 401
    assert response.json()["error"]["message"] == "Invalid or expired verification code."


def test_reused_code_rejected_after_success(client):
    _signup(client)
    code = _code_for()
    assert _verify(client, code).status_code == 200
    reused = _verify(client, code)  # one-time use
    assert reused.status_code == 401
    assert reused.json()["error"]["message"] == "Invalid or expired verification code."


def test_too_many_attempts_locks_the_code(client, db):
    _signup(client)
    code = _code_for()
    wrong = "000000" if code != "000000" else "111111"
    for _ in range(settings.otp_max_attempts):
        assert _verify(client, wrong).status_code == 401  # 5 guesses allowed
    locked = _verify(client, wrong)  # 6th guess → locked
    assert locked.status_code == 429
    assert "Too many attempts" in locked.json()["error"]["message"]
    # Even the correct code no longer works once locked.
    assert _verify(client, code).status_code == 429
    row = _active_code_row(db)
    assert row.attempts >= settings.otp_max_attempts


def test_resend_cooldown_blocks_immediate_resend(client):
    _signup(client)
    response = client.post("/api/v1/auth/verify/resend", json={"email": EMAIL})
    assert response.status_code == 429
    assert "cooldown" in response.json()["error"]["message"].lower()


def test_resend_after_cooldown_invalidates_previous_code(client, db):
    _signup(client)
    old_code = _code_for()
    # Simulate the cooldown elapsing: age the stored code row.
    row = _active_code_row(db)
    row.created_at = datetime.now(UTC) - timedelta(seconds=120)
    db.commit()
    response = client.post("/api/v1/auth/verify/resend", json={"email": EMAIL})
    assert response.status_code == 200
    assert response.json()["expires_in_seconds"] == 300
    new_code = _code_for()
    assert new_code is not None
    # The previous code was invalidated; only the new one opens the session.
    assert _verify(client, old_code).status_code == 401
    assert _verify(client, new_code).status_code == 200
