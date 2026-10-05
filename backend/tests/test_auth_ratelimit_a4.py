"""Task A4: rate limiting — sliding window unit checks + API-level 429s."""

from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import select

from app.core.config import settings
from app.core.errors import ApiException
from app.core.rate_limit import RateLimiter
from app.models.user import VerificationCode

EMAIL = "limited@example.com"
PASSWORD = "correct-horse"


# --- Sliding-window unit behavior -------------------------------------------


class _Clock:
    """Deterministic monotonic clock for window arithmetic."""

    def __init__(self, start=1000.0):
        self.now = start

    def __call__(self):
        return self.now

    def advance(self, seconds):
        self.now += seconds


def test_window_allows_up_to_the_limit_then_blocks():
    clock = _Clock()
    limiter = RateLimiter(clock=clock)
    for _ in range(3):
        limiter.check("k", 3, 60, "Slow down.")
    with pytest.raises(ApiException) as excinfo:
        limiter.check("k", 3, 60, "Slow down.")
    assert excinfo.value.status_code == 429
    assert excinfo.value.code == "rate_limited"
    assert "Try again in" in excinfo.value.message


def test_window_slides_after_the_interval():
    clock = _Clock()
    limiter = RateLimiter(clock=clock)
    for _ in range(3):
        limiter.check("k", 3, 60, "Slow down.")
    clock.advance(61)  # all three events fall out of the window
    limiter.check("k", 3, 60, "Slow down.")  # must not raise


def test_retry_after_counts_down_inside_the_window():
    clock = _Clock()
    limiter = RateLimiter(clock=clock)
    for _ in range(2):
        limiter.check("k", 2, 100, "Slow down.")
    clock.advance(30)  # oldest event has 70s left
    with pytest.raises(ApiException) as excinfo:
        limiter.check("k", 2, 100, "Slow down.")
    assert "Try again in 70 seconds" in excinfo.value.message


def test_limits_are_tracked_per_key_and_can_be_reset():
    clock = _Clock()
    limiter = RateLimiter(clock=clock)
    limiter.check("a", 1, 60, "Slow down.")
    limiter.check("b", 1, 60, "Slow down.")  # other key is unaffected
    limiter.reset("a")
    limiter.check("a", 1, 60, "Slow down.")  # reset cleared the key


# --- API level: login --------------------------------------------------------


def _verified(client, email=EMAIL):
    from app.services.otp_providers import get_otp_provider

    client.post("/api/v1/auth/signup", json={"email": email, "password": PASSWORD})
    code = get_otp_provider("email").last_code(email)
    assert (
        client.post("/api/v1/auth/verify", json={"email": email, "code": code}).status_code == 200
    )


def _login(client, password, email=EMAIL):
    return client.post("/api/v1/auth/login", json={"email": email, "password": password})


def test_login_is_rate_limited_after_the_configured_attempts(client):
    _verified(client)
    for _ in range(settings.login_max_attempts):
        assert _login(client, "wrong-password").status_code == 401
    blocked = _login(client, "wrong-password")  # limit exhausted
    assert blocked.status_code == 429
    assert "Too many login attempts" in blocked.json()["error"]["message"]
    # Even the correct password is refused while the window is exhausted.
    assert _login(client, PASSWORD).status_code == 429


def test_successful_login_resets_the_attempt_window(client):
    _verified(client)
    for _ in range(settings.login_max_attempts - 1):
        assert _login(client, "wrong-password").status_code == 401
    assert _login(client, PASSWORD).status_code == 200  # last allowed slot
    assert _login(client, "wrong-password").status_code == 401  # window was reset


def test_login_limit_is_per_identifier(client):
    _verified(client)
    for _ in range(settings.login_max_attempts + 1):
        _login(client, "wrong-password")
    assert _login(client, "wrong-password").status_code == 429
    # A different identifier has its own budget.
    assert _login(client, "wrong-password", email="other@example.com").status_code == 401


# --- API level: signup / verify / resend ------------------------------------


def test_signup_limit_is_per_identifier(client):
    for _ in range(settings.signup_max_per_hour):
        # Same target: duplicates answer 409 while the budget lasts.
        assert client.post(
            "/api/v1/auth/signup", json={"email": EMAIL, "password": PASSWORD}
        ).status_code in (201, 409)
    exhausted = client.post("/api/v1/auth/signup", json={"email": EMAIL, "password": PASSWORD})
    assert exhausted.status_code == 429
    # A fresh identifier is unaffected.
    fresh = client.post(
        "/api/v1/auth/signup", json={"email": "fresh@example.com", "password": PASSWORD}
    )
    assert fresh.status_code == 201


def test_verify_cap_blocks_after_the_hourly_budget(client):
    client.post("/api/v1/auth/signup", json={"email": EMAIL, "password": PASSWORD})
    for _ in range(settings.otp_verify_max_per_hour):
        # First guesses fail with 401, then the per-code lock answers 429.
        assert client.post(
            "/api/v1/auth/verify", json={"email": EMAIL, "code": "000000"}
        ).status_code in (401, 429)
    capped = client.post("/api/v1/auth/verify", json={"email": EMAIL, "code": "000000"})
    assert capped.status_code == 429
    assert "Too many verification attempts" in capped.json()["error"]["message"]


def _age_latest_code(db, target=EMAIL):
    row = db.scalar(
        select(VerificationCode)
        .where(VerificationCode.target == target)
        .order_by(VerificationCode.id.desc())
    )
    row.created_at = datetime.now(UTC) - timedelta(seconds=120)
    db.commit()


def test_resend_hourly_cap(client, db):
    client.post("/api/v1/auth/signup", json={"email": EMAIL, "password": PASSWORD})
    for _ in range(settings.otp_resend_max_per_hour):
        _age_latest_code(db)
        response = client.post("/api/v1/auth/verify/resend", json={"email": EMAIL})
        assert response.status_code == 200
    _age_latest_code(db)  # cooldown satisfied, but the hourly budget is gone
    capped = client.post("/api/v1/auth/verify/resend", json={"email": EMAIL})
    assert capped.status_code == 429
    assert "Too many resend requests" in capped.json()["error"]["message"]
